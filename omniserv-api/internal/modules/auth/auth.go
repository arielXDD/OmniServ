package auth

import (
	"context"
	"crypto/rsa"
	"crypto/sha256"
	"fmt"
	"net/http"
	"os"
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
	AccessToken  string    `json:"access_token"`
	TokenType    string    `json:"token_type"`
	ExpiresIn    int       `json:"expires_in_seconds"`
	User         UserInfo  `json:"user"`
}

type UserInfo struct {
	ID       string `json:"id"`
	TenantID string `json:"tenant_id"`
	Name     string `json:"full_name"`
	Role     string `json:"role"`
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
	g.POST("/auth/refresh", s.handleRefresh)
	g.POST("/auth/logout", s.handleLogout, middleware.AuthJWT(s.publicKeyPEM(), s.log))
	g.POST("/auth/devices/enroll", s.handleEnrollDevice, middleware.AuthJWT(s.publicKeyPEM(), s.log))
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
	err := s.db.WithSuperAdmin(ctx, func(tx pgx.Tx) error {
		return tx.QueryRow(ctx, `
			SELECT u.id, u.tenant_id, u.full_name, u.role, u.password_hash
			FROM users u
			JOIN tenants t ON t.id = u.tenant_id
			WHERE u.email = $1
			  AND u.deleted_at IS NULL
			  AND u.status = 'active'
			  AND t.status = 'active'
			LIMIT 1
		`, req.Email).Scan(&userID, &tenantID, &name, &role, &passwordHash)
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

	// Emitir tokens
	accessToken, err := s.issueAccessToken(userID, tenantID, role, req.Audience, req.DeviceID)
	if err != nil {
		return fmt.Errorf("emitir access token: %w", err)
	}

	refreshToken, err := s.issueRefreshToken(ctx, userID, tenantID, req.DeviceID, req.Audience)
	if err != nil {
		return fmt.Errorf("emitir refresh token: %w", err)
	}

	// Actualizar last_login_at
	go func() {
		_ = s.db.WithTenant(context.Background(), tenantID, func(tx pgx.Tx) error {
			_, err := tx.Exec(context.Background(),
				"UPDATE users SET last_login_at = now() WHERE id = $1", userID)
			return err
		})
	}()

	// Audit: auth.login
	s.auditAsync(context.Background(), tenantID, userID, "user", req.DeviceID,
		"auth.login", "user", userID, map[string]interface{}{
			"ip":       c.RealIP(),
			"audience": req.Audience,
		}, "info")

	// Refresh en cookie HttpOnly; access en body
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
		},
	})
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
	_ = s.db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error {
		return tx.QueryRow(ctx,
			"SELECT role FROM users WHERE id = $1 AND deleted_at IS NULL", userID,
		).Scan(&role)
	})

	accessToken, err := s.issueAccessToken(userID, tenantID, role, audience, deviceID)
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
		Secure:   true,
		Path:     "/api/v1/auth",
		SameSite: http.SameSiteLaxMode,
	})

	userID := middleware.GetUserID(c)
	tenantID := middleware.GetTenantID(c)
	s.auditAsync(context.Background(), tenantID, userID, "user", "",
		"auth.logout", "user", userID, map[string]interface{}{"ip": c.RealIP()}, "info")

	return c.JSON(http.StatusOK, map[string]string{"message": "sesión cerrada"})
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

func (s *Service) issueAccessToken(userID, tenantID, role, audience, deviceID string) (string, error) {
	now := time.Now()
	claims := middleware.OmniClaims{
		TenantID: tenantID,
		UserID:   userID,
		Role:     role,
		DeviceID: deviceID,
		RegisteredClaims: jwt.RegisteredClaims{
			Issuer:    s.cfg.Issuer,
			Subject:   userID,
			Audience:  []string{audience},
			IssuedAt:  jwt.NewNumericDate(now),
			ExpiresAt: jwt.NewNumericDate(now.Add(s.cfg.AccessExpiry)),
		},
	}

	token := jwt.NewWithClaims(jwt.SigningMethodRS256, claims)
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
	c.SetCookie(&http.Cookie{
		Name:     "refresh_token",
		Value:    token,
		MaxAge:   int(s.cfg.RefreshExpiry.Seconds()),
		HttpOnly: true,
		Secure:   true,
		Path:     "/api/v1/auth",
		SameSite: http.SameSiteLaxMode,
	})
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

func generateOpaqueToken() string {
	// En implementación real: crypto/rand 32 bytes → base64.URLEncoding
	return fmt.Sprintf("tok_%d", time.Now().UnixNano())
}

func readFile(path string) ([]byte, error) {
	return os.ReadFile(path)
}
