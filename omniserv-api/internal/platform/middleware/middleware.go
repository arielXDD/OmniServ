package middleware

import (
	"net/http"
	"strings"

	"github.com/golang-jwt/jwt/v5"
	"github.com/google/uuid"
	"github.com/labstack/echo/v4"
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
	jwt.RegisteredClaims
}

// AuthJWT valida el Bearer token y establece los claims en el contexto de Echo.
// No usa el contexto de RLS aquí (eso lo hace TenantBind); solo verifica la firma.
func AuthJWT(publicKeyPEM []byte, log *zap.Logger) echo.MiddlewareFunc {
	pubKey, err := jwt.ParseRSAPublicKeyFromPEM(publicKeyPEM)
	if err != nil {
		panic("no se pudo parsear la clave pública JWT: " + err.Error())
	}

	return func(next echo.HandlerFunc) echo.HandlerFunc {
		return func(c echo.Context) error {
			authHeader := c.Request().Header.Get("Authorization")
			if authHeader == "" {
				return echo.NewHTTPError(http.StatusUnauthorized, "token requerido")
			}

			parts := strings.SplitN(authHeader, " ", 2)
			if len(parts) != 2 || !strings.EqualFold(parts[0], "bearer") {
				return echo.NewHTTPError(http.StatusUnauthorized, "formato de token inválido")
			}

			tokenStr := parts[1]
			claims := &OmniClaims{}

			token, err := jwt.ParseWithClaims(tokenStr, claims, func(t *jwt.Token) (interface{}, error) {
				if _, ok := t.Method.(*jwt.SigningMethodRSA); !ok {
					return nil, echo.NewHTTPError(http.StatusUnauthorized, "algoritmo de firma inválido")
				}
				return pubKey, nil
			})

			if err != nil || !token.Valid {
				log.Warn("token JWT inválido",
					zap.String("error", err.Error()),
					zap.String("ip", c.RealIP()),
				)
				return echo.NewHTTPError(http.StatusUnauthorized, "token inválido o expirado")
			}
			if claims.MFAPending {
				return echo.NewHTTPError(http.StatusUnauthorized, "falta completar MFA")
			}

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
		return func(c echo.Context) error {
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
		return func(c echo.Context) error {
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
		return func(c echo.Context) error {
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
func GetTenantID(c echo.Context) string {
	v, _ := c.Get(string(CtxTenantID)).(string)
	return v
}

// GetUserID extrae el user_id del contexto Echo de forma segura.
func GetUserID(c echo.Context) string {
	v, _ := c.Get(string(CtxUserID)).(string)
	return v
}

// GetUserRole extrae el rol del contexto Echo de forma segura.
func GetUserRole(c echo.Context) string {
	v, _ := c.Get(string(CtxUserRole)).(string)
	return v
}

// GetDeviceID extrae el device_id del contexto Echo de forma segura.
func GetDeviceID(c echo.Context) string {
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
func RequireModule(names ...string) echo.MiddlewareFunc {
	return func(next echo.HandlerFunc) echo.HandlerFunc {
		return func(c echo.Context) error {
			raw, _ := c.Get(string(CtxModules)).([]string)
			if len(raw) == 0 {
				return next(c)
			}
			for _, n := range names {
				if HasModule(raw, n) {
					return next(c)
				}
			}
			return echo.NewHTTPError(http.StatusForbidden, "módulo no habilitado para este tenant")
		}
	}
}
