package middleware

import (
	"net/http"
	"strings"

	"github.com/golang-jwt/jwt/v5"
	"github.com/google/uuid"
	"github.com/labstack/echo/v5"
	"go.uber.org/zap"
)

// ContextKey claves de contexto para valores almacenados en el request context.
type ContextKey string

const (
	CtxTenantID  ContextKey = "tenant_id"
	CtxUserID    ContextKey = "user_id"
	CtxUserRole  ContextKey = "user_role"
	CtxDeviceID  ContextKey = "device_id"
	CtxAudience  ContextKey = "audience"
	CtxRequestID ContextKey = "request_id"
	CtxModules   ContextKey = "modules"
)

// OmniClaims extiende los claims estándar de JWT con los campos de OmniServ.
type OmniClaims struct {
	TenantID string   `json:"tid"`
	UserID   string   `json:"uid"`
	Role     string   `json:"role"`
	DeviceID string   `json:"did,omitempty"`
	Modules     []string `json:"mods,omitempty"`
	MFAPending  bool     `json:"mfa_pending,omitempty"`
	// MFASetup: token intermedio que solo sirve para dar de alta el MFA obligatorio.
	MFASetup bool `json:"mfa_setup,omitempty"`
	jwt.RegisteredClaims
}

// Audiencias que nunca se aceptan en las rutas normales de la API.
const (
	AudienceLocalUnlock = "local_unlock"
	RoleSuperAdmin      = "superadmin"
	// Un teléfono activado con código de plantilla (M1.3) no es un usuario: tiene rol
	// y audiencia propios, que solo aceptan las rutas /device/*.
	RoleDevice     = "device"
	AudienceDevice = "omniserv-device"
	// Audiencia de la licencia firmada (M1.4): nunca es válida como token de acceso.
	AudienceLicense = "omniserv-license"
)

// ParseToken valida firma (solo RS256), emisor, expiración y audiencia de un JWT.
// allowedAudiences es la lista blanca: el token debe traer exactamente una de ellas.
func ParseToken(tokenStr string, pubKey interface{}, issuer string, allowedAudiences []string) (*OmniClaims, error) {
	claims := &OmniClaims{}
	token, err := jwt.ParseWithClaims(tokenStr, claims, func(t *jwt.Token) (interface{}, error) {
		return pubKey, nil
	},
		jwt.WithValidMethods([]string{jwt.SigningMethodRS256.Alg()}),
		jwt.WithIssuer(issuer),
		jwt.WithExpirationRequired(),
		jwt.WithIssuedAt(),
	)
	if err != nil {
		return nil, err
	}
	if !token.Valid {
		return nil, jwt.ErrTokenInvalidClaims
	}
	if len(claims.Audience) != 1 || !contains(allowedAudiences, claims.Audience[0]) {
		return nil, jwt.ErrTokenInvalidAudience
	}
	return claims, nil
}

func contains(list []string, v string) bool {
	for _, x := range list {
		if strings.TrimSpace(x) == v && v != "" {
			return true
		}
	}
	return false
}

// AuthJWT valida el Bearer token y establece los claims en el contexto de Echo.
// No usa el contexto de RLS aquí (eso lo hace TenantBind); solo verifica el token.
//
// allowedAudiences define qué tokens acepta el grupo de rutas (p. ej. web, pos, mobile).
// Los tokens "local_unlock" se rechazan siempre. Un token de superadmin solo pasa si
// su audiencia está en la lista, y un token con rol superadmin que no traiga esa
// audiencia exclusiva se rechaza (y viceversa).
func AuthJWT(publicKeyPEM []byte, issuer string, allowedAudiences []string, superAdminAudience string, log *zap.Logger) echo.MiddlewareFunc {
	pubKey, err := jwt.ParseRSAPublicKeyFromPEM(publicKeyPEM)
	if err != nil {
		panic("no se pudo parsear la clave pública JWT: " + err.Error())
	}
	if issuer == "" {
		panic("AuthJWT: issuer vacío")
	}
	for _, a := range allowedAudiences {
		if a == AudienceLocalUnlock || a == AudienceLicense {
			panic("AuthJWT: las audiencias local_unlock y de licencia no pueden aceptarse en la API")
		}
	}

	return func(next echo.HandlerFunc) echo.HandlerFunc {
		return func(c *echo.Context) error {
			authHeader := c.Request().Header.Get("Authorization")
			if authHeader == "" {
				return echo.NewHTTPError(http.StatusUnauthorized, "token requerido")
			}

			parts := strings.SplitN(authHeader, " ", 2)
			if len(parts) != 2 || !strings.EqualFold(parts[0], "bearer") {
				return echo.NewHTTPError(http.StatusUnauthorized, "formato de token inválido")
			}

			claims, err := ParseToken(parts[1], pubKey, issuer, allowedAudiences)
			if err != nil {
				log.Warn("token JWT inválido",
					zap.String("error", err.Error()),
					zap.String("ip", c.RealIP()),
				)
				return echo.NewHTTPError(http.StatusUnauthorized, "token inválido o expirado")
			}
			if claims.MFAPending {
				return echo.NewHTTPError(http.StatusUnauthorized, "falta completar MFA")
			}
			// El rol superadmin y su audiencia exclusiva van siempre juntos.
			isAdminAud := superAdminAudience != "" && claims.Audience[0] == superAdminAudience
			if (claims.Role == RoleSuperAdmin) != isAdminAud {
				log.Warn("token JWT con rol y audiencia incoherentes",
					zap.String("role", claims.Role),
					zap.String("ip", c.RealIP()),
				)
				return echo.NewHTTPError(http.StatusUnauthorized, "token inválido o expirado")
			}
			// Igual con el dispositivo: rol "device" ⇔ audiencia de dispositivo.
			if (claims.Role == RoleDevice) != (claims.Audience[0] == AudienceDevice) {
				log.Warn("token JWT de dispositivo incoherente", zap.String("ip", c.RealIP()))
				return echo.NewHTTPError(http.StatusUnauthorized, "token inválido o expirado")
			}
			c.Set(string(CtxAudience), claims.Audience[0])

			// Almacenar claims en el contexto de Echo
			c.Set(string(CtxTenantID), claims.TenantID)
			c.Set(string(CtxUserID), claims.UserID)
			c.Set(string(CtxUserRole), claims.Role)
			c.Set(string(CtxDeviceID), claims.DeviceID)
			c.Set(string(CtxModules), claims.Modules)

			return next(c)
		}
	}
}

// TenantBind establece app.tenant_id en la conexión de PostgreSQL para la request actual.
// Debe ejecutarse DESPUÉS de AuthJWT para que el tenant_id esté disponible en el contexto.
// La inyección real del SET LOCAL ocurre en db.WithTenant(), este middleware solo valida
// que el tenant_id existe en el contexto.
func TenantBind(log *zap.Logger) echo.MiddlewareFunc {
	return func(next echo.HandlerFunc) echo.HandlerFunc {
		return func(c *echo.Context) error {
			role, _ := c.Get(string(CtxUserRole)).(string)
			if role == "superadmin" {
				return next(c)
			}
			tenantID := c.Get(string(CtxTenantID))
			if tenantID == nil || tenantID.(string) == "" {
				log.Error("tenant_id ausente en contexto después de auth")
				return echo.NewHTTPError(http.StatusInternalServerError, "error de contexto de tenant")
			}
			return next(c)
		}
	}
}

// RBAC verifica que el usuario tenga el rol requerido.
// Uso: e.GET("/ventas", handler, middleware.AuthJWT(...), middleware.RBAC("owner", "admin", "cajero"))
func RBAC(allowedRoles ...string) echo.MiddlewareFunc {
	allowed := make(map[string]struct{}, len(allowedRoles))
	for _, r := range allowedRoles {
		allowed[r] = struct{}{}
	}

	return func(next echo.HandlerFunc) echo.HandlerFunc {
		return func(c *echo.Context) error {
			role, _ := c.Get(string(CtxUserRole)).(string)
			if _, ok := allowed[role]; !ok {
				return echo.NewHTTPError(http.StatusForbidden, "rol insuficiente")
			}
			return next(c)
		}
	}
}

// RequestID agrega un request_id único (UUID) a cada request para trazabilidad en logs.
func RequestID() echo.MiddlewareFunc {
	return func(next echo.HandlerFunc) echo.HandlerFunc {
		return func(c *echo.Context) error {
			rid := c.Request().Header.Get(echo.HeaderXRequestID)
			if rid == "" {
				rid = generateRequestID()
			}
			c.Set(string(CtxRequestID), rid)
			c.Response().Header().Set(echo.HeaderXRequestID, rid)
			return next(c)
		}
	}
}

// generateRequestID genera un ID de request simple usando timestamp + random.
// En producción usar uuid.New().String() del paquete google/uuid.
func generateRequestID() string {
	return uuid.NewString()
}

// GetTenantID extrae el tenant_id del contexto Echo de forma segura.
func GetTenantID(c *echo.Context) string {
	v, _ := c.Get(string(CtxTenantID)).(string)
	return v
}

// GetUserID extrae el user_id del contexto Echo de forma segura.
func GetUserID(c *echo.Context) string {
	v, _ := c.Get(string(CtxUserID)).(string)
	return v
}

// GetUserRole extrae el rol del contexto Echo de forma segura.
func GetUserRole(c *echo.Context) string {
	v, _ := c.Get(string(CtxUserRole)).(string)
	return v
}

// GetAudience extrae la audiencia validada del token.
func GetAudience(c *echo.Context) string {
	v, _ := c.Get(string(CtxAudience)).(string)
	return v
}

// GetDeviceID extrae el device_id del contexto Echo de forma segura.
func GetDeviceID(c *echo.Context) string {
	v, _ := c.Get(string(CtxDeviceID)).(string)
	return v
}

func NormalizeModule(name string) string {
	switch strings.ToLower(strings.TrimSpace(name)) {
	case "citas", "agenda":
		return "agenda"
	case "inventario", "inventory", "stock":
		return "inventory"
	case "crm", "clientes":
		return "crm"
	case "pos", "caja":
		return "pos"
	default:
		return strings.ToLower(name)
	}
}

func HasModule(mods []string, want string) bool {
	need := NormalizeModule(want)
	for _, m := range mods {
		if NormalizeModule(m) == need {
			return true
		}
	}
	return false
}

// RequireModule bloquea el endpoint si el tenant no tiene el flag.
// Es fail-closed: sin módulos en el token no se permite nada.
func RequireModule(names ...string) echo.MiddlewareFunc {
	return func(next echo.HandlerFunc) echo.HandlerFunc {
		return func(c *echo.Context) error {
			raw, _ := c.Get(string(CtxModules)).([]string)
			for _, n := range names {
				if HasModule(raw, n) {
					return next(c)
				}
			}
			return echo.NewHTTPError(http.StatusForbidden, "módulo no habilitado para este tenant")
		}
	}
}
