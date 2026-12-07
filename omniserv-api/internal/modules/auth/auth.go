package auth

import (
	"context"
	"crypto/rand"
	"errors"
	"crypto/rsa"
	"crypto/sha256"
	"encoding/base64"
	"fmt"
	"net/http"
	"os"
	"strings"
	"time"

	"github.com/golang-jwt/jwt/v5"
	"github.com/jackc/pgx/v5"
	"github.com/labstack/echo/v5"
	"go.uber.org/zap"
	"golang.org/x/crypto/bcrypt"

	"github.com/ariel/omniserv-api/internal/platform/config"
	"github.com/ariel/omniserv-api/internal/platform/db"
	"github.com/ariel/omniserv-api/internal/platform/middleware"
	"github.com/ariel/omniserv-api/internal/platform/ratelimit"
	"github.com/ariel/omniserv-api/internal/platform/secretbox"
)

// Service implementa la lógica de autenticación del módulo auth.
type Service struct {
	db         *db.Pool
	cfg        *config.JWTConfig
	privateKey *rsa.PrivateKey
	publicKey  *rsa.PublicKey
	log        *zap.Logger
	rl         ratelimit.Limiter
	box        *secretbox.Box
	mfaRoles   map[string]bool
	// Entrar con código al correo (D.35): llave del HMAC, correo y modo desarrollo.
	codeKey  []byte
	codeMail CodeMailer
	codeDev  bool
	// Activar el punto de venta con el código de activación (D.37).
	activationPepper string
}

// NewService crea el servicio de auth cargando las claves RSA desde disco.
// encryptKey (APP_ENCRYPT_KEY) cifra los secretos TOTP; en desarrollo puede venir vacía.
func NewService(pool *db.Pool, cfg *config.JWTConfig, encryptKey string, log *zap.Logger) (*Service, error) {
	privKeyBytes, err := readFile(cfg.PrivateKeyPath)
	if err != nil {
		return nil, fmt.Errorf("leer clave privada JWT: %w", err)
	}
	privKey, err := jwt.ParseRSAPrivateKeyFromPEM(privKeyBytes)
	if err != nil {
		return nil, fmt.Errorf("parsear clave privada JWT: %w", err)
	}

	pubKeyBytes, err := readFile(cfg.PublicKeyPath)
	if err != nil {
		return nil, fmt.Errorf("leer clave pública JWT: %w", err)
	}
	pubKey, err := jwt.ParseRSAPublicKeyFromPEM(pubKeyBytes)
	if err != nil {
		return nil, fmt.Errorf("parsear clave pública JWT: %w", err)
	}

	if encryptKey == "" {
		// Solo desarrollo: config.Load exige APP_ENCRYPT_KEY (≥32) en producción.
		log.Warn("APP_ENCRYPT_KEY vacía: los secretos MFA se cifran con una clave de desarrollo")
		encryptKey = "omniserv-clave-de-desarrollo-no-usar-en-produccion"
	}
	box, err := secretbox.New(encryptKey)
	if err != nil {
		return nil, fmt.Errorf("inicializar cifrado de secretos: %w", err)
	}
	mfaRoles := map[string]bool{}
	for _, r := range cfg.MFARequiredRoles {
		mfaRoles[r] = true
	}

	return &Service{
		db:         pool,
		cfg:        cfg,
		privateKey: privKey,
		publicKey:  pubKey,
		log:        log,
		box:        box,
		mfaRoles:   mfaRoles,
		codeKey:    []byte("pos-codigo:" + encryptKey),
	}, nil
}

// dummyBcryptHash es un hash bcrypt real (costo 12) que se compara cuando el usuario
// no existe, para que "usuario inexistente" tarde lo mismo que "contraseña incorrecta"
// y no se puedan enumerar cuentas por tiempo de respuesta (hallazgo H8).
var dummyBcryptHash = func() []byte {
	h, err := bcrypt.GenerateFromPassword([]byte("omniserv-dummy-timing-password"), 12)
	if err != nil {
		panic("no se pudo generar el hash dummy de bcrypt: " + err.Error())
	}
	return h
}()

// emailFingerprint devuelve un identificador no reversible del email para los logs.
func emailFingerprint(email string) string {
	h := sha256.Sum256([]byte(strings.ToLower(strings.TrimSpace(email))))
	return fmt.Sprintf("%x", h[:8])
}

// ─── DTOs ─────────────────────────────────────────────────────────────────────

type LoginRequest struct {
	Email    string `json:"email"    validate:"required,email"`
	Password string `json:"password" validate:"required,min=8"`
	Audience string `json:"audience" validate:"required,oneof=web pos mobile"`
	DeviceID string `json:"device_id,omitempty"`
}

type LoginResponse struct {
	AccessToken  string   `json:"access_token,omitempty"`
	// RefreshToken solo para audiencias mobile/pos (sin cookies); la web usa la cookie HttpOnly.
	RefreshToken string `json:"refresh_token,omitempty"`
	TokenType    string   `json:"token_type,omitempty"`
	ExpiresIn    int      `json:"expires_in_seconds,omitempty"`
	User         UserInfo `json:"user,omitempty"`
	MFARequired  bool     `json:"mfa_required,omitempty"`
	// MFASetupRequired: el rol exige MFA y el usuario aún no lo configuró.
	MFASetupRequired bool   `json:"mfa_setup_required,omitempty"`
	MFAToken         string `json:"mfa_token,omitempty"`
}

type UserInfo struct {
	ID       string   `json:"id"`
	TenantID string   `json:"tenant_id"`
	Name     string   `json:"full_name"`
	Role        string   `json:"role"`
	Modules     []string `json:"modules"`
	MFAEnabled  bool     `json:"mfa_enabled,omitempty"`
}

type RefreshRequest struct {
	RefreshToken string `json:"refresh_token" validate:"required"`
}

type RefreshResponse struct {
	AccessToken  string `json:"access_token"`
	RefreshToken string `json:"refresh_token"`
	ExpiresIn    int    `json:"expires_in_seconds"`
}

type EnrollDeviceRequest struct {
	PairingCode string `json:"pairing_code" validate:"required,len=8"`
	DeviceName  string `json:"device_name"  validate:"required"`
	DeviceType  string `json:"device_type"  validate:"required,oneof=pos mobile"`
	OSInfo      string `json:"os_info"`
	AppVersion  string `json:"app_version"`
}

// ─── Handlers HTTP ────────────────────────────────────────────────────────────

// RegisterRoutes registra los endpoints del módulo auth en el grupo de API.
func (s *Service) RegisterRoutes(g *echo.Group, rl ratelimit.Limiter) {
	s.rl = rl
	// Rutas de negocio: solo audiencias web/pos/mobile (nunca local_unlock ni superadmin).
	tenantAuth := middleware.AuthJWT(s.publicKeyPEM(), s.cfg.Issuer, s.cfg.Audiences, s.cfg.SuperAdminAudience, s.log)
	// Rutas de plataforma: solo la audiencia exclusiva del superadmin.
	platformAuth := middleware.AuthJWT(s.publicKeyPEM(), s.cfg.Issuer, []string{s.cfg.SuperAdminAudience}, s.cfg.SuperAdminAudience, s.log)
	// Rutas comunes (me, logout): cualquiera de las dos.
	anyAuth := middleware.AuthJWT(s.publicKeyPEM(), s.cfg.Issuer, append(append([]string{}, s.cfg.Audiences...), s.cfg.SuperAdminAudience), s.cfg.SuperAdminAudience, s.log)

	// Límites de intentos por IP, cuenta y dispositivo (hallazgo M1, F1.6).
	lim := func(scope string, rules ...ratelimit.Rule) echo.MiddlewareFunc {
		return ratelimit.Middleware(rl, s.log, scope, rules...)
	}
	byIP := func(n int, w time.Duration) ratelimit.Rule {
		return ratelimit.Rule{Name: "ip", Limit: n, Window: w, Key: ratelimit.ByIP}
	}
	byUser := func(n int, w time.Duration) ratelimit.Rule {
		return ratelimit.Rule{Name: "user", Limit: n, Window: w, Key: ratelimit.ByContext(string(middleware.CtxUserID))}
	}
	loginLimit := lim("login", byIP(20, 5*time.Minute),
		ratelimit.Rule{Name: "cuenta", Limit: 10, Window: 15 * time.Minute, Key: ratelimit.ByJSONField("email")})
	mfaLimit := lim("mfa", byIP(20, 5*time.Minute),
		ratelimit.Rule{Name: "token", Limit: 5, Window: 10 * time.Minute, Key: ratelimit.ByJSONField("mfa_token")})
	platformLimit := lim("platform_login", byIP(10, 15*time.Minute),
		ratelimit.Rule{Name: "cuenta", Limit: 5, Window: 15 * time.Minute, Key: ratelimit.ByJSONField("email")})
	refreshLimit := lim("refresh", byIP(60, time.Minute))
	pinLimit := lim("pin", byIP(30, 5*time.Minute),
		ratelimit.Rule{Name: "dispositivo", Limit: 10, Window: 15 * time.Minute, Key: ratelimit.ByContext(string(middleware.CtxDeviceID))})
	pairingLimit := lim("pairing", byUser(10, time.Hour))
	enrollLimit := lim("enroll", byIP(10, 15*time.Minute), byUser(10, 15*time.Minute))

	g.POST("/auth/login", s.handleLogin, loginLimit)
	// D.35: entrar o poner contraseña con un código al correo (mismos límites que "Mi cuenta").
	codeAskLimit := lim("codigo_pedir", byIP(10, 15*time.Minute),
		ratelimit.Rule{Name: "cuenta", Limit: 5, Window: time.Hour, Key: ratelimit.ByJSONField("email")})
	codeUseLimit := lim("codigo_usar", byIP(30, 15*time.Minute),
		ratelimit.Rule{Name: "cuenta", Limit: 10, Window: 15 * time.Minute, Key: ratelimit.ByJSONField("email")})
	g.POST("/auth/login/codigo/pedir", s.handleRequestLoginCode, codeAskLimit)
	g.POST("/auth/login/codigo", s.handleLoginWithCode, codeUseLimit)
	g.POST("/auth/password/codigo", s.handlePasswordWithCode, codeUseLimit)
	// D.37: activar la terminal con el código de activación y entrar con PIN.
	terminalActivateLimit := lim("terminal_activar", byIP(10, 15*time.Minute))
	terminalPINLimit := lim("terminal_pin", byIP(30, 5*time.Minute),
		ratelimit.Rule{Name: "dispositivo", Limit: 15, Window: 15 * time.Minute, Key: ratelimit.ByJSONField("device_id")})
	g.POST("/auth/terminal/activar", s.handleTerminalActivate, terminalActivateLimit)
	g.POST("/auth/terminal/personas", s.handleTerminalPeople, terminalPINLimit)
	g.POST("/auth/terminal/entrar", s.handleTerminalEnter, terminalPINLimit)
	g.POST("/auth/login/mfa", s.handleLoginMFA, mfaLimit)
	// Alta obligatoria de MFA durante el login (roles de MFA_REQUIRED_ROLES).
	g.POST("/auth/login/mfa/setup", s.handleLoginMFASetup, mfaLimit)
	g.POST("/auth/login/mfa/activate", s.handleLoginMFAActivate, mfaLimit)
	g.POST("/auth/platform/login", s.handlePlatformLogin, platformLimit)
	g.GET("/platform/tenants", s.handlePlatformTenants, platformAuth, middleware.RBAC("superadmin"))
	g.POST("/auth/mfa/setup", s.handleMFASetup, tenantAuth, middleware.TenantBind(s.log))
	g.POST("/auth/mfa/enable", s.handleMFAEnable, tenantAuth, middleware.TenantBind(s.log))
	g.POST("/auth/mfa/disable", s.handleMFADisable, tenantAuth, middleware.TenantBind(s.log))
	g.POST("/auth/refresh", s.handleRefresh, refreshLimit)
	g.POST("/auth/logout", s.handleLogout, anyAuth)
	g.GET("/auth/me", s.handleMe, anyAuth)
	g.GET("/users", s.handleListUsers, tenantAuth, middleware.TenantBind(s.log))
	g.POST("/users", s.handleCreateUser, tenantAuth, middleware.TenantBind(s.log), middleware.RBAC("owner", "admin"))
	g.PATCH("/users/:id", s.handlePatchUser, tenantAuth, middleware.TenantBind(s.log), middleware.RBAC("owner", "admin"))
	// M2.4: PIN del empleado para los teléfonos activados (se verifica offline en la app).
	g.PUT("/users/:id/pin", s.handleSetUserPIN, tenantAuth, middleware.TenantBind(s.log), middleware.RBAC("owner", "admin"))
	g.DELETE("/users/:id/pin", s.handleDeleteUserPIN, tenantAuth, middleware.TenantBind(s.log), middleware.RBAC("owner", "admin"))
	g.GET("/auth/devices", s.handleListDevices, tenantAuth, middleware.TenantBind(s.log), middleware.RBAC("owner", "admin"))
	// M1.8: desvincular un dispositivo (borrado remoto en la app al siguiente contacto).
	g.POST("/auth/devices/:id/revoke", s.handleRevokeDevice, tenantAuth, middleware.TenantBind(s.log), middleware.RBAC("owner", "admin"))
	g.POST("/auth/devices/pairing", s.handleCreatePairing, tenantAuth, middleware.TenantBind(s.log), middleware.RBAC("owner", "admin"), pairingLimit)
	g.POST("/auth/devices/enroll", s.handleEnrollDevice, tenantAuth, enrollLimit)
	// PIN cajero: unlock local de terminal sin red (3.2)
	g.POST("/auth/pin/set", s.handlePINSet, tenantAuth, middleware.TenantBind(s.log), middleware.RBAC("cajero", "admin", "owner"))
	// Verificar PIN: exige sesión ligada a un dispositivo y ya no emite tokens (hallazgo C2).
	g.POST("/auth/pin/verify", s.handlePINVerify, tenantAuth, middleware.TenantBind(s.log), pinLimit)
}

// handleLogin autentica al usuario con email + password y emite access + refresh token.
func (s *Service) handleLogin(c *echo.Context) error {
	var req LoginRequest
	if err := c.Bind(&req); err != nil {
		return echo.NewHTTPError(http.StatusBadRequest, "request inválida")
	}
	// Solo audiencias de negocio: nunca local_unlock ni la del superadmin.
	if !s.isTenantAudience(req.Audience) {
		return echo.NewHTTPError(http.StatusBadRequest, "audience inválida")
	}

	ctx := c.Request().Context()

	// Buscar usuario por email (sin tenant_id en el cuerpo, usamos el de la DB)
	var userID, tenantID, name, role, passwordHash string
	var modules []string
	var mfaEnabled bool
	// Aún no hay tenant: la búsqueda pasa por la función SECURITY DEFINER (migración 014).
	err := s.db.WithNoTenant(ctx, func(tx pgx.Tx) error {
		return tx.QueryRow(ctx, `
			SELECT user_id::text, tenant_id::text, full_name, role, password_hash, modules, mfa_enabled
			FROM auth_lookup_user($1)
		`, req.Email).Scan(&userID, &tenantID, &name, &role, &passwordHash, &modules, &mfaEnabled)
	})
	if err != nil && err != pgx.ErrNoRows {
		s.log.Error("login: buscar usuario", zap.Error(err))
	}
	if err != nil {
		// Timing-safe: hacer el compare igual aunque el usuario no exista
		// para no filtrar si el email está registrado.
		_ = bcrypt.CompareHashAndPassword(dummyBcryptHash, []byte(req.Password))
		s.log.Warn("intento de login fallido - usuario no encontrado",
			zap.String("email_fp", emailFingerprint(req.Email)),
			zap.String("ip", c.RealIP()),
		)
		return echo.NewHTTPError(http.StatusUnauthorized, "credenciales inválidas")
	}

	// Verificar contraseña
	if err := bcrypt.CompareHashAndPassword([]byte(passwordHash), []byte(req.Password)); err != nil {
		s.log.Warn("intento de login fallido - contraseña incorrecta",
			zap.String("user_id", userID),
			zap.String("ip", c.RealIP()),
		)
		// Audit log: auth.login_failed
		s.auditAsync(context.Background(), tenantID, userID, "user", "", "auth.login_failed",
			"user", userID, map[string]interface{}{"ip": c.RealIP()}, "warning")
		return echo.NewHTTPError(http.StatusUnauthorized, "credenciales inválidas")
	}

	return s.finishLogin(c, ctx, loginUser{
		ID: userID, TenantID: tenantID, Name: name, Role: role, Modules: modules, MFAEnabled: mfaEnabled,
	}, req.Audience, req.DeviceID, "password")
}

// loginUser es lo que devuelve auth_lookup_user, ya autenticado por contraseña o por código.
type loginUser struct {
	ID, TenantID, Name, Role string
	Modules                  []string
	MFAEnabled               bool
}

// finishLogin: comprobaciones comunes después de validar la contraseña o el código al
// correo (D.35): terminal vinculada, verificación en dos pasos y emisión de la sesión.
func (s *Service) finishLogin(c *echo.Context, ctx context.Context, u loginUser, audience, deviceID, method string) error {
	userID, tenantID, name, role, modules, mfaEnabled := u.ID, u.TenantID, u.Name, u.Role, u.Modules, u.MFAEnabled
	req := struct{ Audience, DeviceID string }{audience, deviceID}
	// Si el cliente declara un dispositivo, debe estar enrolado y activo en su tenant:
	// el claim "did" es la identidad del dispositivo para sync y PIN.
	if req.DeviceID != "" {
		var ok bool
		err := s.db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error {
			return tx.QueryRow(ctx, `
				SELECT EXISTS(SELECT 1 FROM devices WHERE id::text = $1 AND tenant_id = $2 AND status = 'active')
			`, req.DeviceID, tenantID).Scan(&ok)
		})
		if err != nil || !ok {
			s.auditAsync(context.Background(), tenantID, userID, "user", "", "auth.login_bad_device",
				"user", userID, map[string]interface{}{"ip": c.RealIP()}, "warning")
			return echo.NewHTTPError(http.StatusForbidden, "dispositivo no enrolado o revocado")
		}
	}

	if mfaEnabled {
		pending, err := s.issueMFAToken(userID, tenantID, role, req.Audience, req.DeviceID, modules, false)
		if err != nil {
			return fmt.Errorf("emitir mfa token: %w", err)
		}
		return c.JSON(http.StatusOK, LoginResponse{MFARequired: true, MFAToken: pending})
	}
	// Rol con MFA obligatorio y sin MFA configurado: solo puede darlo de alta.
	if s.mfaRequired(role) {
		setup, err := s.issueMFAToken(userID, tenantID, role, req.Audience, req.DeviceID, modules, true)
		if err != nil {
			return fmt.Errorf("emitir mfa token: %w", err)
		}
		s.auditAsync(context.Background(), tenantID, userID, "user", req.DeviceID, "auth.mfa_setup_required",
			"user", userID, map[string]interface{}{"ip": c.RealIP()}, "info")
		return c.JSON(http.StatusOK, LoginResponse{MFASetupRequired: true, MFAToken: setup})
	}

	s.auditAsync(context.Background(), tenantID, userID, "user", req.DeviceID,
		"auth.login", "user", userID, map[string]interface{}{
			"ip":       c.RealIP(),
			"audience": req.Audience,
			"metodo":   method,
		}, "info")
	return s.respondLogin(c, ctx, userID, tenantID, name, role, req.Audience, req.DeviceID, modules)
}

func (s *Service) respondLogin(c *echo.Context, ctx context.Context, userID, tenantID, name, role, audience, deviceID string, modules []string) error {
	accessToken, err := s.issueAccessToken(userID, tenantID, role, audience, deviceID, modules, false)
	if err != nil {
		return fmt.Errorf("emitir access token: %w", err)
	}
	refreshToken, err := s.issueRefreshToken(ctx, userID, tenantID, deviceID, audience)
	if err != nil {
		return fmt.Errorf("emitir refresh token: %w", err)
	}
	go func() {
		if tenantID == "" {
			return
		}
		_ = s.db.WithTenant(context.Background(), tenantID, func(tx pgx.Tx) error {
			_, err := tx.Exec(context.Background(), "UPDATE users SET last_login_at = now() WHERE id = $1", userID)
			return err
		})
	}()
	s.setRefreshCookie(c, refreshToken)
	bodyRefresh := ""
	if audience == "mobile" || audience == "pos" {
		bodyRefresh = refreshToken
	}
	return c.JSON(http.StatusOK, LoginResponse{
		RefreshToken: bodyRefresh,
		AccessToken:  accessToken,
		TokenType:   "Bearer",
		ExpiresIn:   int(s.cfg.AccessExpiry.Seconds()),
		User: UserInfo{
			ID:       userID,
			TenantID: tenantID,
			Name:     name,
			Role:     role,
			Modules:  modules,
		},
	})
}

func (s *Service) handlePlatformTenants(c *echo.Context) error {
	type row struct {
		ID      string `json:"id"`
		Name    string `json:"name"`
		Slug    string `json:"slug"`
		Status  string `json:"status"`
		Plan    string `json:"plan"`
		Modules []string `json:"modules"`
	}
	var list []row
	err := s.db.WithNoTenant(c.Request().Context(), func(tx pgx.Tx) error {
		rows, err := tx.Query(c.Request().Context(), `
			SELECT id::text, name, slug, status, plan, modules FROM platform_list_tenants()
		`)
		if err != nil {
			return err
		}
		defer rows.Close()
		list = []row{}
		for rows.Next() {
			var r row
			if err := rows.Scan(&r.ID, &r.Name, &r.Slug, &r.Status, &r.Plan, &r.Modules); err != nil {
				return err
			}
			list = append(list, r)
		}
		return rows.Err()
	})
	if err != nil {
		return echo.NewHTTPError(http.StatusInternalServerError, "error al listar tenants")
	}
	return c.JSON(http.StatusOK, list)
}

// handleRefresh rota el refresh token y emite nuevos access + refresh.
func (s *Service) handleRefresh(c *echo.Context) error {
	// Leer refresh desde cookie HttpOnly (web) o body (POS/móvil)
	refreshToken := s.readRefreshToken(c)
	if refreshToken == "" {
		return echo.NewHTTPError(http.StatusUnauthorized, "refresh token requerido")
	}

	ctx := c.Request().Context()
	tokenHash := hashToken(refreshToken)

	// Buscar la familia del refresh token
	var familyID, userID, tenantID, deviceID, audience string
	var generation int
	var expiresAt time.Time
	var revoked bool

	// Aún no hay tenant: se busca por hash con la función SECURITY DEFINER (migración 014).
	err := s.db.WithNoTenant(ctx, func(tx pgx.Tx) error {
		return tx.QueryRow(ctx, `
			SELECT family_id::text, user_id::text, tenant_id::text, COALESCE(device_id::text,''),
			       audience, generation, expires_at, revoked
			FROM auth_refresh_lookup($1)
		`, tokenHash).Scan(&familyID, &userID, &tenantID, &deviceID, &audience, &generation, &expiresAt, &revoked)
	})
	if err != nil {
		if err != pgx.ErrNoRows {
			s.log.Error("refresh: buscar familia", zap.Error(err))
			return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo renovar la sesión")
		}
		s.log.Warn("refresh token desconocido", zap.String("ip", c.RealIP()))
		return echo.NewHTTPError(http.StatusUnauthorized, "refresh token inválido")
	}
	if revoked {
		// Reuse de un token ya rotado o revocado → revocar todas las sesiones del usuario.
		s.revokeOnReuse(ctx, tenantID, userID)
		s.log.Warn("posible reuse de refresh token", zap.String("ip", c.RealIP()))
		return echo.NewHTTPError(http.StatusUnauthorized, "refresh token inválido")
	}

	if time.Now().After(expiresAt) {
		return echo.NewHTTPError(http.StatusUnauthorized, "refresh token expirado")
	}

	// Estado actual del usuario y del negocio: un usuario suspendido o borrado,
	// o un tenant no activo, no puede renovar la sesión (hallazgo H2).
	var role string
	var modules []string
	err = s.db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error {
		return tx.QueryRow(ctx, `
			SELECT u.role, COALESCE(t.modules, '{}')
			FROM users u JOIN tenants t ON t.id = u.tenant_id
			WHERE u.id = $1 AND u.tenant_id = $2
			  AND u.deleted_at IS NULL AND u.status = 'active'
			  AND t.deleted_at IS NULL AND t.status = 'active'
		`, userID, tenantID).Scan(&role, &modules)
	})
	if err != nil {
		if err != pgx.ErrNoRows {
			s.log.Error("refresh: leer estado del usuario", zap.Error(err))
			return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo renovar la sesión")
		}
		if rerr := s.revokeUserSessions(ctx, tenantID, userID, "user_inactive"); rerr != nil {
			s.log.Error("refresh: revocar sesiones de usuario inactivo", zap.Error(rerr))
		}
		s.auditAsync(context.Background(), tenantID, userID, "system", deviceID,
			"auth.refresh_denied", "user", userID, map[string]interface{}{"reason": "user_or_tenant_inactive"}, "warning")
		return echo.NewHTTPError(http.StatusUnauthorized, "sesión no válida")
	}

	// Revocar el token actual (rotación: emitir uno nuevo)
	newRefreshToken, err := s.rotateRefreshToken(ctx, familyID, userID, tenantID, deviceID, audience, generation)
	if err != nil {
		if errors.Is(err, errRefreshAlreadyRotated) {
			return echo.NewHTTPError(http.StatusUnauthorized, "refresh token inválido")
		}
		return fmt.Errorf("rotar refresh token: %w", err)
	}

	accessToken, err := s.issueAccessToken(userID, tenantID, role, audience, deviceID, modules, false)
	if err != nil {
		return fmt.Errorf("emitir access token: %w", err)
	}

	s.setRefreshCookie(c, newRefreshToken)

	return c.JSON(http.StatusOK, RefreshResponse{
		AccessToken:  accessToken,
		RefreshToken: newRefreshToken, // también en body para POS/móvil
		ExpiresIn:    int(s.cfg.AccessExpiry.Seconds()),
	})
}

// handleLogout revoca la familia de refresh token actual.
func (s *Service) handleLogout(c *echo.Context) error {
	refreshToken := s.readRefreshToken(c)
	ctx := c.Request().Context()

	// Solo se revoca un refresh del propio usuario y negocio (el superadmin no tiene refresh).
	if tid := middleware.GetTenantID(c); refreshToken != "" && tid != "" {
		tokenHash := hashToken(refreshToken)
		_ = s.db.WithTenant(ctx, tid, func(tx pgx.Tx) error {
			_, err := tx.Exec(ctx, `
				UPDATE refresh_token_families
				SET revoked_at = now(), revoke_reason = 'logout'
				WHERE token_hash = $1 AND user_id = $2 AND tenant_id = $3 AND revoked_at IS NULL
			`, tokenHash, middleware.GetUserID(c), tid)
			return err
		})
	}

	// Limpiar cookie
	c.SetCookie(&http.Cookie{
		Name:     "refresh_token",
		Value:    "",
		MaxAge:   -1,
		HttpOnly: true,
		Secure:   !isLocalRequest(c),
		Path:     "/api/v1/auth",
		SameSite: http.SameSiteLaxMode,
	})

	userID := middleware.GetUserID(c)
	tenantID := middleware.GetTenantID(c)
	s.auditAsync(context.Background(), tenantID, userID, "user", "",
		"auth.logout", "user", userID, map[string]interface{}{"ip": c.RealIP()}, "info")

	return c.JSON(http.StatusOK, map[string]string{"message": "sesión cerrada"})
}

func (s *Service) handleListUsers(c *echo.Context) error {
	tenantID := middleware.GetTenantID(c)
	type row struct {
		ID       string `json:"id"`
		FullName string `json:"full_name"`
		Email    string `json:"email"`
		Role     string `json:"role"`
		Status   string `json:"status"`
		HasPIN   bool   `json:"has_pin"`
	}
	var list []row
	err := s.db.WithTenant(c.Request().Context(), tenantID, func(tx pgx.Tx) error {
		rows, err := tx.Query(c.Request().Context(), `
			SELECT id::text, full_name, email, role, status, pin_hash IS NOT NULL FROM users
			WHERE tenant_id = $1 AND deleted_at IS NULL
			ORDER BY full_name
		`, tenantID)
		if err != nil {
			return err
		}
		defer rows.Close()
		list = []row{}
		for rows.Next() {
			var r row
			if err := rows.Scan(&r.ID, &r.FullName, &r.Email, &r.Role, &r.Status, &r.HasPIN); err != nil {
				return err
			}
			list = append(list, r)
		}
		return rows.Err()
	})
	if err != nil {
		return echo.NewHTTPError(http.StatusInternalServerError, "error al listar usuarios")
	}
	return c.JSON(http.StatusOK, list)
}

func (s *Service) handleListDevices(c *echo.Context) error {
	tenantID := middleware.GetTenantID(c)
	type row struct {
		ID           string     `json:"id"`
		Name         string     `json:"name"`
		Type         string     `json:"type"`
		Status       string     `json:"status"`
		Pairing      *string    `json:"pairing_code"`
		ExpiresAt    *time.Time `json:"pairing_expires_at"`
		OSInfo       *string    `json:"os_info"`
		AppVersion   *string    `json:"app_version"`
		LastSeenAt   *time.Time `json:"last_seen_at"`
		CreatedAt    time.Time  `json:"created_at"`
		RevokedAt    *time.Time `json:"revoked_at"`
		RevokeReason *string    `json:"revoke_reason"`
		// Origen de la activación (M1): pista del código y plantilla, si se activó con código.
		CodeHint      *string `json:"activation_code_hint"`
		Template      *string `json:"activation_template"`
		SessionActive bool    `json:"session_active"`
	}
	list := []row{}
	err := s.db.WithTenant(c.Request().Context(), tenantID, func(tx pgx.Tx) error {
		rows, err := tx.Query(c.Request().Context(), `
			SELECT d.id::text, d.name, d.type, d.status,
			       CASE WHEN d.status = 'pending' THEN d.pairing_code END, d.pairing_expires_at,
			       d.os_info, d.app_version, d.last_seen_at, d.created_at, d.revoked_at, d.revoke_reason,
			       ac.code_hint, ac.template,
			       COALESCE(ds.revoked_at IS NULL AND ds.expires_at > now(), false)
			FROM devices d
			LEFT JOIN device_sessions ds ON ds.device_id = d.id
			LEFT JOIN activation_codes ac ON ac.id = ds.activation_code_id
			WHERE d.tenant_id = $1
			ORDER BY (d.status = 'revoked'), d.created_at DESC
		`, tenantID)
		if err != nil {
			return err
		}
		defer rows.Close()
		for rows.Next() {
			var r row
			if err := rows.Scan(&r.ID, &r.Name, &r.Type, &r.Status, &r.Pairing, &r.ExpiresAt,
				&r.OSInfo, &r.AppVersion, &r.LastSeenAt, &r.CreatedAt, &r.RevokedAt, &r.RevokeReason,
				&r.CodeHint, &r.Template, &r.SessionActive); err != nil {
				return err
			}
			list = append(list, r)
		}
		return rows.Err()
	})
	if err != nil {
		s.log.Error("listar dispositivos", zap.Error(err))
		return echo.NewHTTPError(http.StatusInternalServerError, "error al listar dispositivos")
	}
	return c.JSON(http.StatusOK, list)
}

// handleRevokeDevice desvincula un dispositivo del negocio (M1.8):
//   - el dispositivo queda "revoked" (sus tokens dejan de servir de inmediato: /device/*
//     y el login con ese device_id verifican el estado en cada petición);
//   - se revoca su sesión de dispositivo y las sesiones de usuario ligadas a él;
//   - la app recibe {"wipe": true} en su siguiente contacto y borra sus datos locales.
func (s *Service) handleRevokeDevice(c *echo.Context) error {
	tenantID := middleware.GetTenantID(c)
	actorID := middleware.GetUserID(c)
	id := c.Param("id")
	var payload struct {
		Reason string `json:"reason"`
	}
	_ = c.Bind(&payload)
	reason := strings.TrimSpace(payload.Reason)
	if len(reason) > 200 {
		reason = reason[:200]
	}
	if reason == "" {
		reason = "desvinculado desde el panel"
	}
	ctx := c.Request().Context()
	var name string
	err := s.db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error {
		if err := tx.QueryRow(ctx, `
			UPDATE devices
			SET status = 'revoked', revoked_at = now(), revoke_reason = $3,
			    pairing_code = NULL, pairing_expires_at = NULL, pin_hash = NULL
			WHERE id::text = $1 AND tenant_id = $2 AND status <> 'revoked'
			RETURNING name
		`, id, tenantID, reason).Scan(&name); err != nil {
			return err
		}
		if _, err := tx.Exec(ctx, `
			UPDATE device_sessions SET revoked_at = now(), revoke_reason = 'device_revoked'
			WHERE device_id::text = $1 AND tenant_id = $2 AND revoked_at IS NULL
		`, id, tenantID); err != nil {
			return err
		}
		_, err := tx.Exec(ctx, `
			UPDATE refresh_token_families SET revoked_at = now(), revoke_reason = 'device_revoked'
			WHERE device_id::text = $1 AND tenant_id = $2 AND revoked_at IS NULL
		`, id, tenantID)
		return err
	})
	if err != nil {
		if errors.Is(err, pgx.ErrNoRows) {
			return echo.NewHTTPError(http.StatusNotFound, "dispositivo no encontrado o ya desvinculado")
		}
		s.log.Error("desvincular dispositivo", zap.Error(err))
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo desvincular el dispositivo")
	}
	s.auditAsync(context.Background(), tenantID, actorID, "user", id, "device.revoked", "device", id,
		map[string]interface{}{"ip": c.RealIP(), "name": name, "reason": reason}, "critical")
	return c.JSON(http.StatusOK, map[string]string{"id": id, "status": "revoked"})
}

func (s *Service) handleCreatePairing(c *echo.Context) error {
	tenantID := middleware.GetTenantID(c)
	userID := middleware.GetUserID(c)
	type req struct {
		Name string `json:"name"`
		Type string `json:"type"`
	}
	var payload req
	if err := c.Bind(&payload); err != nil {
		return echo.NewHTTPError(http.StatusBadRequest, "request inválida")
	}
	if payload.Name == "" {
		payload.Name = "Terminal POS"
	}
	if payload.Type != "pos" && payload.Type != "mobile" {
		payload.Type = "pos"
	}
	code := randomPairingCode()
	var id string
	err := s.db.WithTenant(c.Request().Context(), tenantID, func(tx pgx.Tx) error {
		return tx.QueryRow(c.Request().Context(), `
			INSERT INTO devices (tenant_id, enrolled_by, name, type, pairing_code, pairing_expires_at, status)
			VALUES ($1, $2, $3, $4, $5, now() + interval '15 minutes', 'pending')
			RETURNING id::text
		`, tenantID, userID, payload.Name, payload.Type, code).Scan(&id)
	})
	if err != nil {
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo crear pairing")
	}
	s.auditAsync(context.Background(), tenantID, userID, "user", id, "auth.device_pairing_created", "device", id, map[string]interface{}{"name": payload.Name}, "info")
	return c.JSON(http.StatusCreated, map[string]string{"device_id": id, "pairing_code": code})
}

func randomPairingCode() string {
	const alphabet = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
	b := make([]byte, 8)
	if _, err := rand.Read(b); err != nil {
		return "FALLBACK1"
	}
	out := make([]byte, 8)
	for i := range out {
		out[i] = alphabet[int(b[i])%len(alphabet)]
	}
	return string(out)
}

func (s *Service) handleCreateUser(c *echo.Context) error {
	tenantID := middleware.GetTenantID(c)
	actorID := middleware.GetUserID(c)
	type req struct {
		Email    string `json:"email"`
		Password string `json:"password"`
		FullName string `json:"full_name"`
		Role     string `json:"role"`
	}
	var payload req
	if err := c.Bind(&payload); err != nil {
		return echo.NewHTTPError(http.StatusBadRequest, "request inválida")
	}
	if payload.Email == "" || payload.FullName == "" || len(payload.Password) < 8 {
		return echo.NewHTTPError(http.StatusBadRequest, "email, nombre y password (≥8) requeridos")
	}
	if !validRole(payload.Role) {
		return echo.NewHTTPError(http.StatusBadRequest, "rol inválido")
	}
	if payload.Role == "owner" && middleware.GetUserRole(c) != "owner" {
		return echo.NewHTTPError(http.StatusForbidden, "solo un owner puede crear otro owner")
	}
	hash, err := bcrypt.GenerateFromPassword([]byte(payload.Password), 12)
	if err != nil {
		return echo.NewHTTPError(http.StatusInternalServerError, "error interno")
	}
	var id string
	err = s.db.WithTenant(c.Request().Context(), tenantID, func(tx pgx.Tx) error {
		return tx.QueryRow(c.Request().Context(), `
			INSERT INTO users (tenant_id, email, password_hash, full_name, role, status)
			VALUES ($1, $2, $3, $4, $5, 'active')
			RETURNING id::text
		`, tenantID, payload.Email, string(hash), payload.FullName, payload.Role).Scan(&id)
	})
	if err != nil {
		return echo.NewHTTPError(http.StatusConflict, "no se pudo crear (email duplicado?)")
	}
	s.auditAsync(context.Background(), tenantID, actorID, "user", "", "user.created", "user", id, map[string]interface{}{"role": payload.Role}, "info")
	return c.JSON(http.StatusCreated, map[string]string{"id": id})
}

func (s *Service) handlePatchUser(c *echo.Context) error {
	tenantID := middleware.GetTenantID(c)
	actorID := middleware.GetUserID(c)
	id := c.Param("id")
	type req struct {
		Role   *string `json:"role"`
		Status *string `json:"status"`
	}
	var payload req
	if err := c.Bind(&payload); err != nil {
		return echo.NewHTTPError(http.StatusBadRequest, "request inválida")
	}
	if payload.Role != nil && !validRole(*payload.Role) {
		return echo.NewHTTPError(http.StatusBadRequest, "rol inválido")
	}
	if payload.Status != nil && *payload.Status != "active" && *payload.Status != "suspended" {
		return echo.NewHTTPError(http.StatusBadRequest, "status inválido")
	}
	if payload.Role == nil && payload.Status == nil {
		return echo.NewHTTPError(http.StatusBadRequest, "nada que actualizar")
	}
	actorRole := middleware.GetUserRole(c)
	// Solo un owner asigna el rol owner (misma regla que en handleCreateUser).
	if payload.Role != nil && *payload.Role == "owner" && actorRole != "owner" {
		return echo.NewHTTPError(http.StatusForbidden, "solo un owner puede asignar el rol owner")
	}
	ctx := c.Request().Context()
	var oldRole, oldStatus string
	err := s.db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error {
		if err := tx.QueryRow(ctx, `
			SELECT role, status FROM users
			WHERE id = $1 AND tenant_id = $2 AND deleted_at IS NULL
			FOR UPDATE
		`, id, tenantID).Scan(&oldRole, &oldStatus); err != nil {
			if err == pgx.ErrNoRows {
				return echo.NewHTTPError(http.StatusNotFound, "usuario no encontrado")
			}
			return err
		}
		// Un admin no puede modificar (ni degradar ni suspender) a un owner.
		if oldRole == "owner" && actorRole != "owner" {
			return echo.NewHTTPError(http.StatusForbidden, "solo un owner puede modificar a otro owner")
		}
		losesOwner := oldRole == "owner" &&
			((payload.Role != nil && *payload.Role != "owner") || (payload.Status != nil && *payload.Status != "active"))
		if losesOwner {
			var owners int
			if err := tx.QueryRow(ctx, `
				SELECT COUNT(*) FROM users
				WHERE tenant_id = $1 AND role = 'owner' AND status = 'active' AND deleted_at IS NULL AND id <> $2
			`, tenantID, id).Scan(&owners); err != nil {
				return err
			}
			if owners == 0 {
				return echo.NewHTTPError(http.StatusConflict, "no se puede quitar ni suspender el último owner")
			}
		}
		if payload.Role != nil {
			if _, err := tx.Exec(ctx, `UPDATE users SET role = $1 WHERE id = $2 AND tenant_id = $3`, *payload.Role, id, tenantID); err != nil {
				return err
			}
		}
		if payload.Status != nil {
			if _, err := tx.Exec(ctx, `UPDATE users SET status = $1 WHERE id = $2 AND tenant_id = $3`, *payload.Status, id, tenantID); err != nil {
				return err
			}
		}
		return nil
	})
	if err != nil {
		if he, ok := err.(*echo.HTTPError); ok {
			return he
		}
		s.log.Error("actualizar usuario", zap.Error(err))
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo actualizar")
	}

	roleChanged := payload.Role != nil && *payload.Role != oldRole
	suspended := payload.Status != nil && *payload.Status != "active" && oldStatus == "active"
	// Cambiar el rol o suspender invalida todas las sesiones del usuario (hallazgo H2):
	// el access token vigente caduca solo (≤ AccessExpiry) y ya no se podrá refrescar.
	if roleChanged || suspended {
		reason := "role_changed"
		if suspended {
			reason = "user_suspended"
		}
		if err := s.revokeUserSessions(ctx, tenantID, id, reason); err != nil {
			s.log.Error("revocar sesiones del usuario", zap.Error(err), zap.String("user_id", id))
			return echo.NewHTTPError(http.StatusInternalServerError, "usuario actualizado, pero no se pudieron revocar sus sesiones")
		}
	}

	severity := "warning"
	if oldRole == "owner" || (payload.Role != nil && *payload.Role == "owner") {
		severity = "critical"
	}
	meta := map[string]interface{}{"old_role": oldRole, "old_status": oldStatus}
	if payload.Role != nil {
		meta["new_role"] = *payload.Role
	}
	if payload.Status != nil {
		meta["new_status"] = *payload.Status
	}
	s.auditAsync(context.Background(), tenantID, actorID, "user", "", "user.updated", "user", id, meta, severity)
	return c.JSON(http.StatusOK, map[string]string{"id": id})
}

// revokeUserSessions revoca todas las familias de refresh token activas de un usuario.
func (s *Service) revokeUserSessions(ctx context.Context, tenantID, userID, reason string) error {
	return s.db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error {
		_, err := tx.Exec(ctx, `
			UPDATE refresh_token_families
			SET revoked_at = now(), revoke_reason = $3
			WHERE user_id = $1 AND tenant_id = $2 AND revoked_at IS NULL
		`, userID, tenantID, reason)
		return err
	})
}

func validRole(r string) bool {
	switch r {
	case "owner", "admin", "cajero", "tecnico", "solo_agenda":
		return true
	}
	return false
}

func (s *Service) handleMe(c *echo.Context) error {
	tenantID := middleware.GetTenantID(c)
	userID := middleware.GetUserID(c)
	if middleware.GetUserRole(c) == "superadmin" {
		var info UserInfo
		err := s.db.WithNoTenant(c.Request().Context(), func(tx pgx.Tx) error {
			return tx.QueryRow(c.Request().Context(), `
				SELECT id::text, full_name FROM auth_get_superadmin($1)
			`, userID).Scan(&info.ID, &info.Name)
		})
		if err != nil {
			return echo.NewHTTPError(http.StatusUnauthorized, "sesión inválida")
		}
		info.Role = "superadmin"
		info.Modules = []string{}
		return c.JSON(http.StatusOK, info)
	}
	var info UserInfo
	info.Modules = []string{}
	err := s.db.WithTenant(c.Request().Context(), tenantID, func(tx pgx.Tx) error {
		return tx.QueryRow(c.Request().Context(), `
			SELECT u.id::text, u.tenant_id::text, u.full_name, u.role, COALESCE(t.modules, '{}'), u.mfa_enabled
			FROM users u JOIN tenants t ON t.id = u.tenant_id
			WHERE u.id = $1 AND u.deleted_at IS NULL
		`, userID).Scan(&info.ID, &info.TenantID, &info.Name, &info.Role, &info.Modules, &info.MFAEnabled)
	})
	if err != nil {
		return echo.NewHTTPError(http.StatusUnauthorized, "sesión inválida")
	}
	return c.JSON(http.StatusOK, info)
}

// handleEnrollDevice enrola un dispositivo POS o móvil con un código de pairing.
func (s *Service) handleEnrollDevice(c *echo.Context) error {
	var req EnrollDeviceRequest
	if err := c.Bind(&req); err != nil {
		return echo.NewHTTPError(http.StatusBadRequest, "request inválida")
	}

	tenantID := middleware.GetTenantID(c)
	userID := middleware.GetUserID(c)
	ctx := c.Request().Context()

	var deviceID string
	err := s.db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error {
		// Verificar pairing code válido y no expirado
		row := tx.QueryRow(ctx, `
			SELECT id FROM devices
			WHERE tenant_id = $1
			  AND pairing_code = $2
			  AND pairing_expires_at > now()
			  AND status = 'pending'
		`, tenantID, req.PairingCode)
		if err := row.Scan(&deviceID); err != nil {
			return fmt.Errorf("pairing code inválido o expirado")
		}

		// Activar el dispositivo
		_, err := tx.Exec(ctx, `
			UPDATE devices
			SET status = 'active',
			    pairing_code = NULL,
			    pairing_expires_at = NULL,
			    enrolled_by = $1,
			    name = $2,
			    type = $3,
			    os_info = $4,
			    app_version = $5,
			    last_seen_at = now()
			WHERE id = $6
		`, userID, req.DeviceName, req.DeviceType, req.OSInfo, req.AppVersion, deviceID)
		return err
	})
	if err != nil {
		return echo.NewHTTPError(http.StatusBadRequest, "código de emparejamiento inválido o expirado")
	}

	s.auditAsync(context.Background(), tenantID, userID, "user", deviceID,
		"auth.device_enrolled", "device", deviceID,
		map[string]interface{}{"device_name": req.DeviceName, "type": req.DeviceType}, "info")

	return c.JSON(http.StatusOK, map[string]string{
		"device_id": deviceID,
		"message":   "dispositivo enrolado correctamente",
	})
}

// ─── Lógica interna ───────────────────────────────────────────────────────────

func (s *Service) issueAccessToken(userID, tenantID, role, audience, deviceID string, modules []string, mfaPending bool) (string, error) {
	now := time.Now()
	exp := s.cfg.AccessExpiry
	if mfaPending {
		exp = 5 * time.Minute
	}
	claims := middleware.OmniClaims{
		TenantID:    tenantID,
		UserID:      userID,
		Role:        role,
		DeviceID:    deviceID,
		Modules:     modules,
		MFAPending:  mfaPending,
		RegisteredClaims: jwt.RegisteredClaims{
			Issuer:    s.cfg.Issuer,
			Subject:   userID,
			Audience:  []string{audience},
			IssuedAt:  jwt.NewNumericDate(now),
			ExpiresAt: jwt.NewNumericDate(now.Add(exp)),
		},
	}

	token := jwt.NewWithClaims(jwt.SigningMethodRS256, claims)
	token.Header["kid"] = "omniserv-key-2026-v1"
	return token.SignedString(s.privateKey)
}

func (s *Service) issueRefreshToken(ctx context.Context, userID, tenantID, deviceID, audience string) (string, error) {
	// Generar token opaco aleatorio (32 bytes → base64)
	rawToken := generateOpaqueToken()
	tokenHash := hashToken(rawToken)
	expiresAt := time.Now().Add(s.cfg.RefreshExpiry)

	var devIDPtr *string
	if deviceID != "" {
		devIDPtr = &deviceID
	}

	err := s.db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error {
		_, err := tx.Exec(ctx, `
			INSERT INTO refresh_token_families
			    (user_id, tenant_id, device_id, token_hash, generation, audience, expires_at)
			VALUES ($1, $2, $3, $4, 1, $5, $6)
		`, userID, tenantID, devIDPtr, tokenHash, audience, expiresAt)
		return err
	})
	if err != nil {
		return "", fmt.Errorf("guardar refresh token: %w", err)
	}

	return rawToken, nil
}

func (s *Service) rotateRefreshToken(ctx context.Context, familyID, userID, tenantID, deviceID, audience string, generation int) (string, error) {
	newToken := generateOpaqueToken()
	newHash := hashToken(newToken)
	expiresAt := time.Now().Add(s.cfg.RefreshExpiry)

	err := s.db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error {
		// Revocar token actual; si otra petición ya lo rotó, no se emite otro.
		tag, err := tx.Exec(ctx, `
			UPDATE refresh_token_families
			SET revoked_at = now(), revoke_reason = 'rotated'
			WHERE id = $1 AND tenant_id = $2 AND revoked_at IS NULL
		`, familyID, tenantID)
		if err != nil {
			return err
		}
		if tag.RowsAffected() != 1 {
			return errRefreshAlreadyRotated
		}

		var devIDPtr *string
		if deviceID != "" {
			devIDPtr = &deviceID
		}

		// Insertar nueva generación
		_, err = tx.Exec(ctx, `
			INSERT INTO refresh_token_families
			    (user_id, tenant_id, device_id, token_hash, generation, audience, expires_at)
			VALUES ($1, $2, $3, $4, $5, $6, $7)
		`, userID, tenantID, devIDPtr, newHash, generation+1, audience, expiresAt)
		return err
	})
	if err != nil {
		return "", err
	}

	return newToken, nil
}

// errRefreshAlreadyRotated: el refresh se rotó en paralelo (dos pestañas); se trata como inválido.
var errRefreshAlreadyRotated = errors.New("refresh token ya rotado")

// revokeOnReuse se llama cuando se presenta un refresh ya revocado: revoca todas
// las sesiones del usuario en su negocio y lo audita como crítico.
func (s *Service) revokeOnReuse(ctx context.Context, tenantID, userID string) {
	if err := s.revokeUserSessions(ctx, tenantID, userID, "reuse_detected"); err != nil {
		s.log.Error("revocar sesiones por reuse de refresh", zap.Error(err))
	}
	s.auditAsync(ctx, tenantID, userID, "system", "",
		"auth.refresh_reuse_detected", "user", userID,
		map[string]interface{}{"action": "all_sessions_revoked"}, "critical")
}

func (s *Service) setRefreshCookie(c *echo.Context, token string) {
	secure := s.cfg.Issuer != "" && !isLocalRequest(c)
	c.SetCookie(&http.Cookie{
		Name:     "refresh_token",
		Value:    token,
		MaxAge:   int(s.cfg.RefreshExpiry.Seconds()),
		HttpOnly: true,
		Secure:   secure,
		Path:     "/api/v1/auth",
		SameSite: http.SameSiteLaxMode,
	})
}

func isLocalRequest(c *echo.Context) bool {
	h := c.Request().Host
	return strings.HasPrefix(h, "localhost") || strings.HasPrefix(h, "127.0.0.1")
}

func (s *Service) readRefreshToken(c *echo.Context) string {
	// Primero intentar desde cookie (web)
	cookie, err := c.Cookie("refresh_token")
	if err == nil && cookie.Value != "" {
		return cookie.Value
	}
	// Fallback: body JSON (POS/móvil)
	var body RefreshRequest
	_ = c.Bind(&body)
	return body.RefreshToken
}

func (s *Service) isTenantAudience(aud string) bool {
	if aud == "" || aud == middleware.AudienceLocalUnlock || aud == s.cfg.SuperAdminAudience ||
		aud == middleware.AudienceDevice || aud == middleware.AudienceLicense {
		return false
	}
	for _, a := range s.cfg.Audiences {
		if strings.TrimSpace(a) == aud {
			return true
		}
	}
	return false
}

func (s *Service) publicKeyPEM() []byte {
	b, _ := readFile(s.cfg.PublicKeyPath)
	return b
}

// auditAsync registra un evento de auditoría de forma asíncrona (no bloquea el handler).
func (s *Service) auditAsync(ctx context.Context, tenantID, actorID, actorType, deviceID, action, resourceType, resourceID string, metadata map[string]interface{}, severity string) {
	if severity == "warning" || severity == "critical" || action == "auth.login_failed" || action == "auth.mfa_failed" {
		s.log.Warn("SECURITY_AUTH_ALERT: Alerta de autenticación/seguridad detectada",
			zap.String("action", action),
			zap.String("severity", severity),
			zap.String("tenant_id", tenantID),
			zap.String("actor_id", actorID),
			zap.String("device_id", deviceID),
			zap.Any("metadata", metadata),
		)
	}

	go func() {
		// Con tenant: la fila se escribe bajo la RLS de ese negocio.
		// Sin tenant (superadmin/sistema): tenant_id NULL, permitido por la política de audit_logs.
		run := s.db.WithNoTenant
		if tenantID != "" {
			run = func(ctx context.Context, fn func(pgx.Tx) error) error { return s.db.WithTenant(ctx, tenantID, fn) }
		}
		_ = run(context.Background(), func(tx pgx.Tx) error {
			var tenIDPtr, actIDPtr, devIDPtr, resIDPtr *string
			if tenantID != "" {
				tenIDPtr = &tenantID
			}
			if actorID != "" {
				actIDPtr = &actorID
			}
			if deviceID != "" {
				devIDPtr = &deviceID
			}
			if resourceID != "" {
				resIDPtr = &resourceID
			}
			_, err := tx.Exec(context.Background(), `
				INSERT INTO audit_logs (tenant_id, actor_id, actor_type, device_id, action, resource_type, resource_id, metadata, severity)
				VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9)
			`, tenIDPtr, actIDPtr, actorType, devIDPtr, action, resourceType, resIDPtr, metadata, severity)
			return err
		})
	}()
}

// ─── Utilidades ───────────────────────────────────────────────────────────────

func hashToken(token string) string {
	h := sha256.Sum256([]byte(token))
	return fmt.Sprintf("%x", h)
}

// generateOpaqueToken genera un token opaco de 32 bytes usando crypto/rand.
// Equivalente a un token apto para keystore del OS: alta entropía, no predecible.
func generateOpaqueToken() string {
	b := make([]byte, 32)
	if _, err := rand.Read(b); err != nil {
		// Esto nunca debería ocurrir en hardware normal; si falla, el servidor no puede
		// emitir tokens seguros y debe abortar.
		panic("crypto/rand no disponible: " + err.Error())
	}
	return base64.URLEncoding.EncodeToString(b)
}

// handlePINSet establece o actualiza el PIN de unlock local de un cajero en su dispositivo.
// El PIN se almacena como bcrypt hash en la tabla devices.pin_hash.
// NO es un mecanismo de autenticación de red: sirve para desbloquear la terminal
// después de inactividad sin requerir credenciales completas ni conexión.
func (s *Service) handlePINSet(c *echo.Context) error {
	tenantID := middleware.GetTenantID(c)
	userID := middleware.GetUserID(c)
	deviceID := middleware.GetDeviceID(c)
	if deviceID == "" {
		return echo.NewHTTPError(http.StatusBadRequest, "device_id requerido en token para establecer PIN")
	}
	type req struct {
		PIN string `json:"pin"` // 4-8 dígitos
	}
	var payload req
	if err := c.Bind(&payload); err != nil {
		return echo.NewHTTPError(http.StatusBadRequest, "request inválida")
	}
	if l := len(payload.PIN); l < 4 || l > 8 {
		return echo.NewHTTPError(http.StatusBadRequest, "PIN debe tener entre 4 y 8 dígitos")
	}
	for _, ch := range payload.PIN {
		if ch < '0' || ch > '9' {
			return echo.NewHTTPError(http.StatusBadRequest, "PIN solo puede contener dígitos")
		}
	}
	pinHash, err := bcrypt.GenerateFromPassword([]byte(payload.PIN), 12)
	if err != nil {
		return echo.NewHTTPError(http.StatusInternalServerError, "error al hashear PIN")
	}
	err = s.db.WithTenant(c.Request().Context(), tenantID, func(tx pgx.Tx) error {
		_, err := tx.Exec(c.Request().Context(), `
			UPDATE devices SET pin_hash = $1, pin_set_at = now(),
			       pin_failed_attempts = 0, pin_locked_until = NULL
			WHERE id = $2 AND tenant_id = $3
		`, string(pinHash), deviceID, tenantID)
		return err
	})
	if err != nil {
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo guardar el PIN")
	}
	s.auditAsync(c.Request().Context(), tenantID, userID, "user", deviceID,
		"auth.pin_set", "device", deviceID,
		map[string]interface{}{"ip": c.RealIP()}, "info")
	return c.JSON(http.StatusOK, map[string]bool{"pin_set": true})
}

// Parámetros del bloqueo de PIN por dispositivo.
const (
	pinMaxAttempts  = 5
	pinBaseLockout  = time.Minute
	pinMaxLockout   = 24 * time.Hour
)

// pinLockoutFor devuelve el bloqueo tras `failed` intentos fallidos:
// a partir del 5.º, 1 min, 2 min, 4 min… hasta 24 h (backoff exponencial).
func pinLockoutFor(failed int) time.Duration {
	if failed < pinMaxAttempts {
		return 0
	}
	d := pinBaseLockout
	for i := pinMaxAttempts; i < failed && d < pinMaxLockout; i++ {
		d *= 2
	}
	if d > pinMaxLockout {
		d = pinMaxLockout
	}
	return d
}

// handlePINVerify verifica el PIN del dispositivo para desbloquear la terminal tras inactividad.
// Exige una sesión válida cuyo token esté ligado al dispositivo (claim "did") y NO emite
// ningún token: solo responde si el PIN es correcto. Tras 5 fallos seguidos el dispositivo
// queda bloqueado con backoff exponencial y se audita con severidad crítica.
func (s *Service) handlePINVerify(c *echo.Context) error {
	tenantID := middleware.GetTenantID(c)
	userID := middleware.GetUserID(c)
	deviceID := middleware.GetDeviceID(c)
	if deviceID == "" {
		return echo.NewHTTPError(http.StatusBadRequest, "la sesión no está ligada a un dispositivo")
	}
	type req struct {
		PIN string `json:"pin"`
	}
	var payload req
	if err := c.Bind(&payload); err != nil || payload.PIN == "" {
		return echo.NewHTTPError(http.StatusBadRequest, "pin requerido")
	}
	ctx := c.Request().Context()

	// Todo en una transacción con la fila bloqueada (FOR UPDATE): los intentos
	// concurrentes sobre el mismo dispositivo se serializan y el contador no se salta.
	var failed int
	var lock time.Duration
	var retryAfter time.Duration
	err := s.db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error {
		var pinHash string
		var pinSetAt, lockedUntil *time.Time
		if err := tx.QueryRow(ctx, `
			SELECT COALESCE(pin_hash,''), pin_set_at, pin_failed_attempts, pin_locked_until
			FROM devices
			WHERE id = $1 AND tenant_id = $2 AND status = 'active'
			FOR UPDATE
		`, deviceID, tenantID).Scan(&pinHash, &pinSetAt, &failed, &lockedUntil); err != nil {
			_ = bcrypt.CompareHashAndPassword(dummyBcryptHash, []byte(payload.PIN))
			return echo.NewHTTPError(http.StatusUnauthorized, "dispositivo o PIN inválido")
		}
		if lockedUntil != nil && time.Now().Before(*lockedUntil) {
			retryAfter = time.Until(*lockedUntil)
			return echo.NewHTTPError(http.StatusTooManyRequests, "PIN bloqueado por demasiados intentos; espere o inicie sesión de nuevo")
		}
		if pinHash == "" {
			return echo.NewHTTPError(http.StatusUnauthorized, "PIN no configurado en este dispositivo")
		}
		// PIN expira a los 90 días para forzar rotación
		if pinSetAt != nil && time.Since(*pinSetAt) > 90*24*time.Hour {
			return echo.NewHTTPError(http.StatusUnauthorized, "PIN expirado; solicite al administrador que lo renueve")
		}
		if bcrypt.CompareHashAndPassword([]byte(pinHash), []byte(payload.PIN)) != nil {
			failed++
			lock = pinLockoutFor(failed)
			_, err := tx.Exec(ctx, `
				UPDATE devices
				SET pin_failed_attempts = $3,
				    pin_locked_until = CASE WHEN $4::bigint > 0 THEN now() + make_interval(secs => $4::bigint) ELSE NULL END
				WHERE id = $1 AND tenant_id = $2
			`, deviceID, tenantID, failed, int64(lock.Seconds()))
			return err // commit del contador; el 401 se decide fuera
		}
		failed = 0
		_, err := tx.Exec(ctx, `
			UPDATE devices SET pin_failed_attempts = 0, pin_locked_until = NULL, last_seen_at = now()
			WHERE id = $1 AND tenant_id = $2
		`, deviceID, tenantID)
		return err
	})
	if err != nil {
		if he, ok := err.(*echo.HTTPError); ok {
			if retryAfter > 0 {
				c.Response().Header().Set("Retry-After", fmt.Sprintf("%d", int(retryAfter.Seconds())+1))
			}
			return he
		}
		s.log.Error("verificar PIN", zap.Error(err))
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo verificar el PIN")
	}
	if failed > 0 {
		severity := "warning"
		if lock > 0 {
			severity = "critical"
		}
		s.auditAsync(ctx, tenantID, userID, "user", deviceID,
			"auth.pin_failed", "device", deviceID,
			map[string]interface{}{"ip": c.RealIP(), "failed_attempts": failed, "locked_seconds": int(lock.Seconds())}, severity)
		return echo.NewHTTPError(http.StatusUnauthorized, "PIN incorrecto")
	}
	s.auditAsync(ctx, tenantID, userID, "user", deviceID,
		"auth.pin_unlock", "device", deviceID,
		map[string]interface{}{"ip": c.RealIP()}, "info")
	return c.JSON(http.StatusOK, map[string]bool{"valid": true})
}

func readFile(path string) ([]byte, error) {
	return os.ReadFile(path)
}
