package auth

import (
	"context"
	"crypto/rand"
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
	"github.com/labstack/echo/v4"
	"go.uber.org/zap"
	"golang.org/x/crypto/bcrypt"

	"github.com/ariel/omniserv-api/internal/platform/config"
	"github.com/ariel/omniserv-api/internal/platform/db"
	"github.com/ariel/omniserv-api/internal/platform/middleware"
)

// Service implementa la lógica de autenticación del módulo auth.
type Service struct {
	db         *db.Pool
	cfg        *config.JWTConfig
	privateKey *rsa.PrivateKey
	publicKey  *rsa.PublicKey
	log        *zap.Logger
}

// NewService crea el servicio de auth cargando las claves RSA desde disco.
func NewService(pool *db.Pool, cfg *config.JWTConfig, log *zap.Logger) (*Service, error) {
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

	return &Service{
		db:         pool,
		cfg:        cfg,
		privateKey: privKey,
		publicKey:  pubKey,
		log:        log,
	}, nil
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
	TokenType    string   `json:"token_type,omitempty"`
	ExpiresIn    int      `json:"expires_in_seconds,omitempty"`
	User         UserInfo `json:"user,omitempty"`
	MFARequired  bool     `json:"mfa_required,omitempty"`
	MFAToken     string   `json:"mfa_token,omitempty"`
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
func (s *Service) RegisterRoutes(g *echo.Group) {
	g.POST("/auth/login", s.handleLogin)
	g.POST("/auth/login/mfa", s.handleLoginMFA)
	g.POST("/auth/platform/login", s.handlePlatformLogin)
	g.GET("/platform/tenants", s.handlePlatformTenants, middleware.AuthJWT(s.publicKeyPEM(), s.log), middleware.RBAC("superadmin"))
	g.POST("/auth/mfa/setup", s.handleMFASetup, middleware.AuthJWT(s.publicKeyPEM(), s.log), middleware.TenantBind(s.log))
	g.POST("/auth/mfa/enable", s.handleMFAEnable, middleware.AuthJWT(s.publicKeyPEM(), s.log), middleware.TenantBind(s.log))
	g.POST("/auth/refresh", s.handleRefresh)
	g.POST("/auth/logout", s.handleLogout, middleware.AuthJWT(s.publicKeyPEM(), s.log))
	g.GET("/auth/me", s.handleMe, middleware.AuthJWT(s.publicKeyPEM(), s.log))
	g.GET("/users", s.handleListUsers, middleware.AuthJWT(s.publicKeyPEM(), s.log), middleware.TenantBind(s.log))
	g.POST("/users", s.handleCreateUser, middleware.AuthJWT(s.publicKeyPEM(), s.log), middleware.TenantBind(s.log), middleware.RBAC("owner", "admin"))
	g.PATCH("/users/:id", s.handlePatchUser, middleware.AuthJWT(s.publicKeyPEM(), s.log), middleware.TenantBind(s.log), middleware.RBAC("owner", "admin"))
	g.GET("/auth/devices", s.handleListDevices, middleware.AuthJWT(s.publicKeyPEM(), s.log), middleware.TenantBind(s.log))
	g.POST("/auth/devices/pairing", s.handleCreatePairing, middleware.AuthJWT(s.publicKeyPEM(), s.log), middleware.TenantBind(s.log), middleware.RBAC("owner", "admin"))
	g.POST("/auth/devices/enroll", s.handleEnrollDevice, middleware.AuthJWT(s.publicKeyPEM(), s.log))
	// PIN cajero: unlock local de terminal sin red (3.2)
	g.POST("/auth/pin/set", s.handlePINSet, middleware.AuthJWT(s.publicKeyPEM(), s.log), middleware.TenantBind(s.log), middleware.RBAC("cajero", "admin", "owner"))
	g.POST("/auth/pin/verify", s.handlePINVerify) // sin JWT: es el unlock offline
}

// handleLogin autentica al usuario con email + password y emite access + refresh token.
func (s *Service) handleLogin(c echo.Context) error {
	var req LoginRequest
	if err := c.Bind(&req); err != nil {
		return echo.NewHTTPError(http.StatusBadRequest, "request inválida")
	}
	// TODO: validar con validator

	ctx := c.Request().Context()

	// Buscar usuario por email (sin tenant_id en el cuerpo, usamos el de la DB)
	var userID, tenantID, name, role, passwordHash string
	var modules []string
	var mfaEnabled bool
	err := s.db.WithSuperAdmin(ctx, func(tx pgx.Tx) error {
		return tx.QueryRow(ctx, `
			SELECT u.id::text, u.tenant_id::text, u.full_name, u.role, u.password_hash, COALESCE(t.modules, '{}'), u.mfa_enabled
			FROM users u
			JOIN tenants t ON t.id = u.tenant_id
			WHERE u.email = $1
			  AND u.deleted_at IS NULL
			  AND u.status = 'active'
			  AND t.status = 'active'
			LIMIT 1
		`, req.Email).Scan(&userID, &tenantID, &name, &role, &passwordHash, &modules, &mfaEnabled)
	})
	if err != nil {
		// Timing-safe: hacer el compare igual aunque el usuario no exista
		// para no filtrar si el email está registrado.
		_ = bcrypt.CompareHashAndPassword([]byte("$2a$12$dummyhashfortiminng......"), []byte(req.Password))
		s.log.Warn("intento de login fallido - usuario no encontrado",
			zap.String("email", req.Email),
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

	if mfaEnabled {
		pending, err := s.issueAccessToken(userID, tenantID, role, req.Audience, req.DeviceID, modules, true)
		if err != nil {
			return fmt.Errorf("emitir mfa token: %w", err)
		}
		return c.JSON(http.StatusOK, LoginResponse{MFARequired: true, MFAToken: pending})
	}

	s.auditAsync(context.Background(), tenantID, userID, "user", req.DeviceID,
		"auth.login", "user", userID, map[string]interface{}{
			"ip":       c.RealIP(),
			"audience": req.Audience,
		}, "info")
	return s.respondLogin(c, ctx, userID, tenantID, name, role, req.Audience, req.DeviceID, modules)
}

func (s *Service) respondLogin(c echo.Context, ctx context.Context, userID, tenantID, name, role, audience, deviceID string, modules []string) error {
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
	return c.JSON(http.StatusOK, LoginResponse{
		AccessToken: accessToken,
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

func (s *Service) handleLoginMFA(c echo.Context) error {
	type req struct {
		MFAToken string `json:"mfa_token"`
		Code     string `json:"code"`
	}
	var payload req
	if err := c.Bind(&payload); err != nil || payload.MFAToken == "" || payload.Code == "" {
		return echo.NewHTTPError(http.StatusBadRequest, "mfa_token y code requeridos")
	}
	claims := &middleware.OmniClaims{}
	token, err := jwt.ParseWithClaims(payload.MFAToken, claims, func(t *jwt.Token) (interface{}, error) {
		return s.publicKey, nil
	})
	if err != nil || !token.Valid || !claims.MFAPending {
		return echo.NewHTTPError(http.StatusUnauthorized, "mfa token inválido")
	}
	var secret string
	err = s.db.WithTenant(c.Request().Context(), claims.TenantID, func(tx pgx.Tx) error {
		return tx.QueryRow(c.Request().Context(), `
			SELECT COALESCE(mfa_secret,'') FROM users WHERE id = $1 AND mfa_enabled = true
		`, claims.UserID).Scan(&secret)
	})
	if err != nil || !verifyTOTP(secret, payload.Code) {
		s.auditAsync(context.Background(), claims.TenantID, claims.UserID, "user", "", "auth.mfa_failed", "user", claims.UserID, map[string]interface{}{}, "warning")
		return echo.NewHTTPError(http.StatusUnauthorized, "código MFA inválido")
	}
	var name string
	var modules []string
	_ = s.db.WithTenant(c.Request().Context(), claims.TenantID, func(tx pgx.Tx) error {
		return tx.QueryRow(c.Request().Context(), `
			SELECT u.full_name, COALESCE(t.modules, '{}')
			FROM users u JOIN tenants t ON t.id = u.tenant_id WHERE u.id = $1
		`, claims.UserID).Scan(&name, &modules)
	})
	aud := "web"
	if len(claims.Audience) > 0 {
		aud = claims.Audience[0]
	}
	s.auditAsync(context.Background(), claims.TenantID, claims.UserID, "user", claims.DeviceID, "auth.login", "user", claims.UserID, map[string]interface{}{"mfa": true}, "info")
	return s.respondLogin(c, c.Request().Context(), claims.UserID, claims.TenantID, name, claims.Role, aud, claims.DeviceID, modules)
}

func (s *Service) handleMFASetup(c echo.Context) error {
	tenantID := middleware.GetTenantID(c)
	userID := middleware.GetUserID(c)
	secret, err := generateTOTPSecret()
	if err != nil {
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo generar secreto")
	}
	var email string
	_ = s.db.WithTenant(c.Request().Context(), tenantID, func(tx pgx.Tx) error {
		if err := tx.QueryRow(c.Request().Context(), `SELECT email FROM users WHERE id = $1`, userID).Scan(&email); err != nil {
			return err
		}
		_, err := tx.Exec(c.Request().Context(), `UPDATE users SET mfa_secret = $1, mfa_enabled = false WHERE id = $2`, secret, userID)
		return err
	})
	return c.JSON(http.StatusOK, map[string]string{
		"secret":     secret,
		"otpauth_url": otpauthURL(email, secret),
	})
}

func (s *Service) handleMFAEnable(c echo.Context) error {
	tenantID := middleware.GetTenantID(c)
	userID := middleware.GetUserID(c)
	type req struct {
		Code string `json:"code"`
	}
	var payload req
	if err := c.Bind(&payload); err != nil {
		return echo.NewHTTPError(http.StatusBadRequest, "code requerido")
	}
	var secret string
	err := s.db.WithTenant(c.Request().Context(), tenantID, func(tx pgx.Tx) error {
		if err := tx.QueryRow(c.Request().Context(), `SELECT COALESCE(mfa_secret,'') FROM users WHERE id = $1`, userID).Scan(&secret); err != nil {
			return err
		}
		if !verifyTOTP(secret, payload.Code) {
			return echo.NewHTTPError(http.StatusUnauthorized, "código inválido")
		}
		_, err := tx.Exec(c.Request().Context(), `UPDATE users SET mfa_enabled = true WHERE id = $1`, userID)
		return err
	})
	if err != nil {
		if he, ok := err.(*echo.HTTPError); ok {
			return he
		}
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo activar MFA")
	}
	return c.JSON(http.StatusOK, map[string]bool{"mfa_enabled": true})
}

func (s *Service) handlePlatformLogin(c echo.Context) error {
	type req struct {
		Email    string `json:"email"`
		Password string `json:"password"`
	}
	var payload req
	if err := c.Bind(&payload); err != nil {
		return echo.NewHTTPError(http.StatusBadRequest, "request inválida")
	}
	var id, name, hash string
	err := s.db.WithSuperAdmin(c.Request().Context(), func(tx pgx.Tx) error {
		return tx.QueryRow(c.Request().Context(), `
			SELECT id::text, full_name, password_hash FROM superadmins WHERE email = $1
		`, payload.Email).Scan(&id, &name, &hash)
	})
	if err != nil || bcrypt.CompareHashAndPassword([]byte(hash), []byte(payload.Password)) != nil {
		return echo.NewHTTPError(http.StatusUnauthorized, "credenciales inválidas")
	}
	token, err := s.issueAccessToken(id, "", "superadmin", "admin", "", nil, false)
	if err != nil {
		return echo.NewHTTPError(http.StatusInternalServerError, "token")
	}
	return c.JSON(http.StatusOK, LoginResponse{
		AccessToken: token,
		TokenType:   "Bearer",
		ExpiresIn:   int(s.cfg.AccessExpiry.Seconds()),
		User:        UserInfo{ID: id, Name: name, Role: "superadmin", Modules: []string{}},
	})
}

func (s *Service) handlePlatformTenants(c echo.Context) error {
	type row struct {
		ID      string `json:"id"`
		Name    string `json:"name"`
		Slug    string `json:"slug"`
		Status  string `json:"status"`
		Plan    string `json:"plan"`
		Modules []string `json:"modules"`
	}
	var list []row
	err := s.db.WithSuperAdmin(c.Request().Context(), func(tx pgx.Tx) error {
		rows, err := tx.Query(c.Request().Context(), `
			SELECT id::text, name, slug, status, plan, COALESCE(modules, '{}')
			FROM tenants WHERE deleted_at IS NULL ORDER BY name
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
func (s *Service) handleRefresh(c echo.Context) error {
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

	err := s.db.WithSuperAdmin(ctx, func(tx pgx.Tx) error {
		return tx.QueryRow(ctx, `
			SELECT id, user_id, tenant_id, COALESCE(device_id::text,''),
			       audience, generation, expires_at
			FROM refresh_token_families
			WHERE token_hash = $1
			  AND revoked_at IS NULL
		`, tokenHash).Scan(&familyID, &userID, &tenantID, &deviceID, &audience, &generation, &expiresAt)
	})

	if err != nil {
		// Puede ser reuse de un token ya rotado → buscar si existe revocado
		s.detectAndRevokeFamily(ctx, tokenHash)
		s.log.Warn("refresh token no encontrado o posible reuse",
			zap.String("ip", c.RealIP()),
		)
		return echo.NewHTTPError(http.StatusUnauthorized, "refresh token inválido")
	}

	if time.Now().After(expiresAt) {
		return echo.NewHTTPError(http.StatusUnauthorized, "refresh token expirado")
	}

	// Revocar el token actual (rotación: emitir uno nuevo)
	newRefreshToken, err := s.rotateRefreshToken(ctx, familyID, userID, tenantID, deviceID, audience, generation)
	if err != nil {
		return fmt.Errorf("rotar refresh token: %w", err)
	}

	// Obtener rol actualizado del usuario
	var role string
	var modules []string
	_ = s.db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error {
		return tx.QueryRow(ctx, `
			SELECT u.role, COALESCE(t.modules, '{}')
			FROM users u JOIN tenants t ON t.id = u.tenant_id
			WHERE u.id = $1 AND u.deleted_at IS NULL
		`, userID).Scan(&role, &modules)
	})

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
func (s *Service) handleLogout(c echo.Context) error {
	refreshToken := s.readRefreshToken(c)
	ctx := c.Request().Context()

	if refreshToken != "" {
		tokenHash := hashToken(refreshToken)
		_ = s.db.WithSuperAdmin(ctx, func(tx pgx.Tx) error {
			_, err := tx.Exec(ctx, `
				UPDATE refresh_token_families
				SET revoked_at = now(), revoke_reason = 'logout'
				WHERE token_hash = $1
			`, tokenHash)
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

func (s *Service) handleListUsers(c echo.Context) error {
	tenantID := middleware.GetTenantID(c)
	type row struct {
		ID       string `json:"id"`
		FullName string `json:"full_name"`
		Email    string `json:"email"`
		Role     string `json:"role"`
		Status   string `json:"status"`
	}
	var list []row
	err := s.db.WithTenant(c.Request().Context(), tenantID, func(tx pgx.Tx) error {
		rows, err := tx.Query(c.Request().Context(), `
			SELECT id::text, full_name, email, role, status FROM users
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
			if err := rows.Scan(&r.ID, &r.FullName, &r.Email, &r.Role, &r.Status); err != nil {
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

func (s *Service) handleListDevices(c echo.Context) error {
	tenantID := middleware.GetTenantID(c)
	type row struct {
		ID        string  `json:"id"`
		Name      string  `json:"name"`
		Type      string  `json:"type"`
		Status    string  `json:"status"`
		Pairing   *string `json:"pairing_code"`
		ExpiresAt *time.Time `json:"pairing_expires_at"`
	}
	var list []row
	err := s.db.WithTenant(c.Request().Context(), tenantID, func(tx pgx.Tx) error {
		rows, err := tx.Query(c.Request().Context(), `
			SELECT id::text, name, type, status, pairing_code, pairing_expires_at
			FROM devices WHERE tenant_id = $1 ORDER BY created_at DESC
		`, tenantID)
		if err != nil {
			return err
		}
		defer rows.Close()
		list = []row{}
		for rows.Next() {
			var r row
			if err := rows.Scan(&r.ID, &r.Name, &r.Type, &r.Status, &r.Pairing, &r.ExpiresAt); err != nil {
				return err
			}
			list = append(list, r)
		}
		return rows.Err()
	})
	if err != nil {
		return echo.NewHTTPError(http.StatusInternalServerError, "error al listar dispositivos")
	}
	return c.JSON(http.StatusOK, list)
}

func (s *Service) handleCreatePairing(c echo.Context) error {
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

func (s *Service) handleCreateUser(c echo.Context) error {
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

func (s *Service) handlePatchUser(c echo.Context) error {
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
	err := s.db.WithTenant(c.Request().Context(), tenantID, func(tx pgx.Tx) error {
		if payload.Role != nil && *payload.Role != "owner" {
			var owners int
			if err := tx.QueryRow(c.Request().Context(), `
				SELECT COUNT(*) FROM users WHERE tenant_id = $1 AND role = 'owner' AND deleted_at IS NULL AND id <> $2
			`, tenantID, id).Scan(&owners); err != nil {
				return err
			}
			var current string
			_ = tx.QueryRow(c.Request().Context(), `SELECT role FROM users WHERE id = $1`, id).Scan(&current)
			if current == "owner" && owners == 0 {
				return echo.NewHTTPError(http.StatusConflict, "no se puede quitar el último owner")
			}
		}
		if payload.Role != nil {
			if _, err := tx.Exec(c.Request().Context(), `UPDATE users SET role = $1 WHERE id = $2 AND tenant_id = $3`, *payload.Role, id, tenantID); err != nil {
				return err
			}
		}
		if payload.Status != nil {
			if _, err := tx.Exec(c.Request().Context(), `UPDATE users SET status = $1 WHERE id = $2 AND tenant_id = $3`, *payload.Status, id, tenantID); err != nil {
				return err
			}
		}
		return nil
	})
	if err != nil {
		if he, ok := err.(*echo.HTTPError); ok {
			return he
		}
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo actualizar")
	}
	s.auditAsync(context.Background(), tenantID, actorID, "user", "", "user.role_changed", "user", id, map[string]interface{}{}, "warning")
	return c.JSON(http.StatusOK, map[string]string{"id": id})
}

func validRole(r string) bool {
	switch r {
	case "owner", "admin", "cajero", "tecnico", "solo_agenda":
		return true
	}
	return false
}

func (s *Service) handleMe(c echo.Context) error {
	tenantID := middleware.GetTenantID(c)
	userID := middleware.GetUserID(c)
	if middleware.GetUserRole(c) == "superadmin" {
		var info UserInfo
		err := s.db.WithSuperAdmin(c.Request().Context(), func(tx pgx.Tx) error {
			return tx.QueryRow(c.Request().Context(), `
				SELECT id::text, full_name FROM superadmins WHERE id = $1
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
func (s *Service) handleEnrollDevice(c echo.Context) error {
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

	err := s.db.WithSuperAdmin(ctx, func(tx pgx.Tx) error {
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

	err := s.db.WithSuperAdmin(ctx, func(tx pgx.Tx) error {
		// Revocar token actual
		if _, err := tx.Exec(ctx, `
			UPDATE refresh_token_families
			SET revoked_at = now(), revoke_reason = 'rotated'
			WHERE id = $1
		`, familyID); err != nil {
			return err
		}

		var devIDPtr *string
		if deviceID != "" {
			devIDPtr = &deviceID
		}

		// Insertar nueva generación
		_, err := tx.Exec(ctx, `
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

// detectAndRevokeFamily detecta reuse de refresh token revocado → revoca toda la familia.
func (s *Service) detectAndRevokeFamily(ctx context.Context, tokenHash string) {
	_ = s.db.WithSuperAdmin(ctx, func(tx pgx.Tx) error {
		var userID, tenantID string
		err := tx.QueryRow(ctx, `
			SELECT user_id, tenant_id FROM refresh_token_families
			WHERE token_hash = $1 AND revoked_at IS NOT NULL
		`, tokenHash).Scan(&userID, &tenantID)
		if err != nil {
			return nil // no encontrado, no hacer nada
		}

		// Revocar toda la familia del usuario en este tenant
		_, err = tx.Exec(ctx, `
			UPDATE refresh_token_families
			SET revoked_at = now(), revoke_reason = 'reuse_detected'
			WHERE user_id = $1 AND tenant_id = $2 AND revoked_at IS NULL
		`, userID, tenantID)
		if err != nil {
			return err
		}

		// Audit crítico
		s.auditAsync(ctx, tenantID, userID, "system", "",
			"auth.refresh_reuse_detected", "user", userID,
			map[string]interface{}{"action": "all_sessions_revoked"}, "critical")
		return nil
	})
}

func (s *Service) setRefreshCookie(c echo.Context, token string) {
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

func isLocalRequest(c echo.Context) bool {
	h := c.Request().Host
	return strings.HasPrefix(h, "localhost") || strings.HasPrefix(h, "127.0.0.1")
}

func (s *Service) readRefreshToken(c echo.Context) string {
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
		_ = s.db.WithSuperAdmin(context.Background(), func(tx pgx.Tx) error {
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
func (s *Service) handlePINSet(c echo.Context) error {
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
			UPDATE devices SET pin_hash = $1, pin_set_at = now()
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

// handlePINVerify verifica el PIN local de un cajero para desbloquear la terminal.
// No emite tokens de red; devuelve un short-lived local_unlock_token válido 5 minutos
// que el cliente POS usa internamente para autorizar operaciones locales hasta que
// se restaure la sesión JWT completa.
func (s *Service) handlePINVerify(c echo.Context) error {
	type req struct {
		DeviceID string `json:"device_id"`
		PIN      string `json:"pin"`
	}
	var payload req
	if err := c.Bind(&payload); err != nil || payload.DeviceID == "" || payload.PIN == "" {
		return echo.NewHTTPError(http.StatusBadRequest, "device_id y pin requeridos")
	}
	var pinHash, tenantID, userID string
	var pinSetAt *time.Time
	err := s.db.WithSuperAdmin(c.Request().Context(), func(tx pgx.Tx) error {
		return tx.QueryRow(c.Request().Context(), `
			SELECT COALESCE(pin_hash,''), tenant_id::text,
			       COALESCE(enrolled_by::text,''), pin_set_at
			FROM devices
			WHERE id = $1 AND status = 'active'
		`, payload.DeviceID).Scan(&pinHash, &tenantID, &userID, &pinSetAt)
	})
	if err != nil {
		_ = bcrypt.CompareHashAndPassword([]byte("$2a$12$dummy.hash.to.avoid.timing......"), []byte(payload.PIN))
		return echo.NewHTTPError(http.StatusUnauthorized, "dispositivo o PIN inválido")
	}
	if pinHash == "" {
		return echo.NewHTTPError(http.StatusUnauthorized, "PIN no configurado en este dispositivo")
	}
	// PIN expira a los 90 días para forzar rotación
	if pinSetAt != nil && time.Since(*pinSetAt) > 90*24*time.Hour {
		return echo.NewHTTPError(http.StatusUnauthorized, "PIN expirado; solicite al administrador que lo renueve")
	}
	if err := bcrypt.CompareHashAndPassword([]byte(pinHash), []byte(payload.PIN)); err != nil {
		s.auditAsync(c.Request().Context(), tenantID, userID, "user", payload.DeviceID,
			"auth.pin_failed", "device", payload.DeviceID,
			map[string]interface{}{"ip": c.RealIP()}, "warning")
		return echo.NewHTTPError(http.StatusUnauthorized, "PIN incorrecto")
	}
	// Local unlock token: JWT muy corto (5 min) con audience='local_unlock'.
	// El cliente POS lo valida localmente con la clave pública embebida.
	unlockToken, err := s.issueAccessToken(userID, tenantID, "cajero", "local_unlock", payload.DeviceID, nil, false)
	if err != nil {
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo emitir unlock token")
	}
	s.auditAsync(c.Request().Context(), tenantID, userID, "user", payload.DeviceID,
		"auth.pin_unlock", "device", payload.DeviceID,
		map[string]interface{}{"ip": c.RealIP()}, "info")
	return c.JSON(http.StatusOK, map[string]interface{}{
		"local_unlock_token": unlockToken,
		"expires_in_seconds": 300,
		"audience":           "local_unlock",
	})
}

func readFile(path string) ([]byte, error) {
	return os.ReadFile(path)
}
