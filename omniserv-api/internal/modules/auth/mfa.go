package auth

// MFA (TOTP) reforzado — hallazgo H3, tarea F1.7.
//
//   - El secreto se guarda cifrado (AES-GCM, secretbox) con el id del usuario como contexto.
//   - Un secreto nuevo queda pendiente (mfa_pending_secret) hasta confirmarlo con un código:
//     reconfigurar nunca deja la cuenta sin MFA a medio camino.
//   - Configurar o desactivar exige reautenticación (contraseña y, si ya hay MFA, un código).
//   - Los roles de MFA_REQUIRED_ROLES (por defecto owner y superadmin en producción) no pueden
//     entrar sin MFA: el login devuelve mfa_setup_required y un token de 5 min que solo sirve
//     para dar de alta el MFA (/auth/login/mfa/setup y /auth/login/mfa/activate).
//   - Intentos: 5 por mfa_token (rate limit de la ruta) y 10 por usuario cada 15 min,
//     contados después de verificar la firma del token (no se puede bloquear a otro).

import (
	"context"
	"errors"
	"fmt"
	"net/http"
	"time"

	"github.com/golang-jwt/jwt/v5"
	"github.com/jackc/pgx/v5"
	"github.com/labstack/echo/v5"
	"go.uber.org/zap"
	"golang.org/x/crypto/bcrypt"

	"github.com/ariel/omniserv-api/internal/platform/middleware"
)

const (
	mfaUserLimit  = 10
	mfaUserWindow = 15 * time.Minute
	mfaTokenTTL   = 5 * time.Minute
)

type mfaSetupResponse struct {
	Secret     string `json:"secret"`
	OtpauthURL string `json:"otpauth_url"`
}

// mfaRequired indica si el rol debe tener MFA obligatoriamente.
func (s *Service) mfaRequired(role string) bool {
	return s.mfaRoles[role]
}

func userSecretCtx(userID string) string        { return "user:" + userID }
func superadminSecretCtx(adminID string) string { return "superadmin:" + adminID }

// allowMFAAttempt aplica el límite por usuario (después de verificar el token).
func (s *Service) allowMFAAttempt(ctx context.Context, subject string) bool {
	if s.rl == nil {
		return true
	}
	ok, _, err := s.rl.Allow(ctx, "mfa:usuario:"+hashToken(subject), mfaUserLimit, mfaUserWindow)
	return err != nil || ok
}

// issueMFAToken emite el token intermedio del login (5 min, no sirve en la API).
// setup=true: el usuario aún no tiene MFA y solo puede darlo de alta.
func (s *Service) issueMFAToken(userID, tenantID, role, audience, deviceID string, modules []string, setup bool) (string, error) {
	now := time.Now()
	claims := middleware.OmniClaims{
		TenantID:   tenantID,
		UserID:     userID,
		Role:       role,
		DeviceID:   deviceID,
		Modules:    modules,
		MFAPending: true,
		MFASetup:   setup,
		RegisteredClaims: jwt.RegisteredClaims{
			Issuer:    s.cfg.Issuer,
			Subject:   userID,
			Audience:  []string{audience},
			IssuedAt:  jwt.NewNumericDate(now),
			ExpiresAt: jwt.NewNumericDate(now.Add(mfaTokenTTL)),
		},
	}
	token := jwt.NewWithClaims(jwt.SigningMethodRS256, claims)
	token.Header["kid"] = "omniserv-key-2026-v1"
	return token.SignedString(s.privateKey)
}

// parseMFAToken valida un token intermedio de MFA (firma, emisor, audiencia, exp).
func (s *Service) parseMFAToken(raw string, setup bool) (*middleware.OmniClaims, error) {
	auds := append(append([]string{}, s.cfg.Audiences...), s.cfg.SuperAdminAudience)
	claims, err := middleware.ParseToken(raw, s.publicKey, s.cfg.Issuer, auds)
	if err != nil || !claims.MFAPending || claims.MFASetup != setup {
		return nil, errors.New("mfa token inválido")
	}
	isAdminAud := claims.Audience[0] == s.cfg.SuperAdminAudience
	if (claims.Role == middleware.RoleSuperAdmin) != isAdminAud {
		return nil, errors.New("mfa token inválido")
	}
	return claims, nil
}

// ─── Estado del MFA en la base de datos ───────────────────────────────────────

type mfaState struct {
	enabled bool
	secret  string // cifrado
	pending string // cifrado
}

func (s *Service) loadMFAState(ctx context.Context, claims *middleware.OmniClaims) (mfaState, error) {
	var st mfaState
	var secret, pending *string
	var err error
	if claims.Role == middleware.RoleSuperAdmin {
		err = s.db.WithNoTenant(ctx, func(tx pgx.Tx) error {
			return tx.QueryRow(ctx, `SELECT mfa_enabled, mfa_secret, mfa_pending_secret FROM auth_superadmin_mfa_state($1)`,
				claims.UserID).Scan(&st.enabled, &secret, &pending)
		})
	} else {
		err = s.db.WithTenant(ctx, claims.TenantID, func(tx pgx.Tx) error {
			return tx.QueryRow(ctx, `
				SELECT mfa_enabled, mfa_secret, mfa_pending_secret FROM users
				WHERE id = $1 AND tenant_id = $2 AND deleted_at IS NULL AND status = 'active'
			`, claims.UserID, claims.TenantID).Scan(&st.enabled, &secret, &pending)
		})
	}
	if secret != nil {
		st.secret = *secret
	}
	if pending != nil {
		st.pending = *pending
	}
	return st, err
}

func secretCtx(claims *middleware.OmniClaims) string {
	if claims.Role == middleware.RoleSuperAdmin {
		return superadminSecretCtx(claims.UserID)
	}
	return userSecretCtx(claims.UserID)
}

// checkCode descifra el secreto y verifica el código. Si el secreto estaba en texto
// plano (heredado), lo vuelve a guardar cifrado.
func (s *Service) checkCode(ctx context.Context, claims *middleware.OmniClaims, stored, code string) bool {
	secret, legacy, err := s.box.Open(stored, secretCtx(claims))
	if err != nil || secret == "" || !verifyTOTP(secret, code) {
		return false
	}
	if legacy {
		if sealed, err := s.box.Seal(secret, secretCtx(claims)); err == nil {
			if claims.Role == middleware.RoleSuperAdmin {
				_ = s.db.WithNoTenant(ctx, func(tx pgx.Tx) error {
					_, err := tx.Exec(ctx, `SELECT auth_superadmin_store_mfa_secret($1, $2)`, claims.UserID, sealed)
					return err
				})
			} else {
				_ = s.db.WithTenant(ctx, claims.TenantID, func(tx pgx.Tx) error {
					_, err := tx.Exec(ctx, `UPDATE users SET mfa_secret = $1 WHERE id = $2 AND tenant_id = $3 AND mfa_enabled`,
						sealed, claims.UserID, claims.TenantID)
					return err
				})
			}
		}
	}
	return true
}

// newPendingSecret genera un secreto, lo guarda cifrado como pendiente y devuelve
// el secreto en claro (solo esta vez) para que el usuario lo cargue en su app.
func (s *Service) newPendingSecret(ctx context.Context, claims *middleware.OmniClaims, label string) (*mfaSetupResponse, error) {
	secret, err := generateTOTPSecret()
	if err != nil {
		return nil, err
	}
	sealed, err := s.box.Seal(secret, secretCtx(claims))
	if err != nil {
		return nil, err
	}
	if claims.Role == middleware.RoleSuperAdmin {
		err = s.db.WithNoTenant(ctx, func(tx pgx.Tx) error {
			_, err := tx.Exec(ctx, `SELECT auth_superadmin_set_pending_mfa($1, $2)`, claims.UserID, sealed)
			return err
		})
	} else {
		err = s.db.WithTenant(ctx, claims.TenantID, func(tx pgx.Tx) error {
			tag, err := tx.Exec(ctx, `UPDATE users SET mfa_pending_secret = $1 WHERE id = $2 AND tenant_id = $3`,
				sealed, claims.UserID, claims.TenantID)
			if err == nil && tag.RowsAffected() != 1 {
				err = pgx.ErrNoRows
			}
			return err
		})
	}
	if err != nil {
		return nil, err
	}
	return &mfaSetupResponse{Secret: secret, OtpauthURL: otpauthURL(label, secret)}, nil
}

// activatePending verifica el código contra el secreto pendiente y lo activa.
func (s *Service) activatePending(ctx context.Context, claims *middleware.OmniClaims, code string) error {
	st, err := s.loadMFAState(ctx, claims)
	if err != nil {
		return err
	}
	if st.pending == "" {
		return echo.NewHTTPError(http.StatusBadRequest, "no hay un MFA pendiente de activar; inicie la configuración")
	}
	secret, _, err := s.box.Open(st.pending, secretCtx(claims))
	if err != nil || !verifyTOTP(secret, code) {
		return echo.NewHTTPError(http.StatusUnauthorized, "código inválido")
	}
	if claims.Role == middleware.RoleSuperAdmin {
		return s.db.WithNoTenant(ctx, func(tx pgx.Tx) error {
			var ok bool
			return tx.QueryRow(ctx, `SELECT COALESCE(auth_superadmin_activate_mfa($1), false)`, claims.UserID).Scan(&ok)
		})
	}
	return s.db.WithTenant(ctx, claims.TenantID, func(tx pgx.Tx) error {
		_, err := tx.Exec(ctx, `
			UPDATE users SET mfa_secret = mfa_pending_secret, mfa_pending_secret = NULL, mfa_enabled = true
			WHERE id = $1 AND tenant_id = $2 AND mfa_pending_secret IS NOT NULL
		`, claims.UserID, claims.TenantID)
		return err
	})
}

// ─── Login con MFA ────────────────────────────────────────────────────────────

type mfaLoginReq struct {
	MFAToken string `json:"mfa_token"`
	Code     string `json:"code"`
}

// handleLoginMFA completa el login de un usuario que ya tiene MFA activo.
func (s *Service) handleLoginMFA(c *echo.Context) error {
	var payload mfaLoginReq
	if err := c.Bind(&payload); err != nil || payload.MFAToken == "" || payload.Code == "" {
		return echo.NewHTTPError(http.StatusBadRequest, "mfa_token y code requeridos")
	}
	ctx := c.Request().Context()
	claims, err := s.parseMFAToken(payload.MFAToken, false)
	if err != nil || claims.Role == middleware.RoleSuperAdmin {
		return echo.NewHTTPError(http.StatusUnauthorized, "mfa token inválido")
	}
	if !s.allowMFAAttempt(ctx, claims.UserID) {
		return echo.NewHTTPError(http.StatusTooManyRequests, "demasiados intentos; espere antes de volver a intentar")
	}
	st, err := s.loadMFAState(ctx, claims)
	if err != nil || !st.enabled || !s.checkCode(ctx, claims, st.secret, payload.Code) {
		s.auditAsync(context.Background(), claims.TenantID, claims.UserID, "user", "", "auth.mfa_failed", "user", claims.UserID, map[string]interface{}{"ip": c.RealIP()}, "warning")
		return echo.NewHTTPError(http.StatusUnauthorized, "código MFA inválido")
	}
	return s.finishTenantLogin(c, claims, map[string]interface{}{"mfa": true})
}

// finishTenantLogin relee nombre y módulos y emite la sesión completa.
func (s *Service) finishTenantLogin(c *echo.Context, claims *middleware.OmniClaims, meta map[string]interface{}) error {
	ctx := c.Request().Context()
	var name string
	var modules []string
	err := s.db.WithTenant(ctx, claims.TenantID, func(tx pgx.Tx) error {
		return tx.QueryRow(ctx, `
			SELECT u.full_name, COALESCE(t.modules, '{}')
			FROM users u JOIN tenants t ON t.id = u.tenant_id
			WHERE u.id = $1 AND u.status = 'active' AND u.deleted_at IS NULL AND t.status = 'active'
		`, claims.UserID).Scan(&name, &modules)
	})
	if err != nil {
		return echo.NewHTTPError(http.StatusUnauthorized, "sesión no válida")
	}
	meta["ip"] = c.RealIP()
	s.auditAsync(context.Background(), claims.TenantID, claims.UserID, "user", claims.DeviceID, "auth.login", "user", claims.UserID, meta, "info")
	return s.respondLogin(c, ctx, claims.UserID, claims.TenantID, name, claims.Role, claims.Audience[0], claims.DeviceID, modules)
}

// handleLoginMFASetup: primer paso del alta obligatoria de MFA durante el login.
func (s *Service) handleLoginMFASetup(c *echo.Context) error {
	var payload mfaLoginReq
	if err := c.Bind(&payload); err != nil || payload.MFAToken == "" {
		return echo.NewHTTPError(http.StatusBadRequest, "mfa_token requerido")
	}
	ctx := c.Request().Context()
	claims, err := s.parseMFAToken(payload.MFAToken, true)
	if err != nil {
		return echo.NewHTTPError(http.StatusUnauthorized, "mfa token inválido")
	}
	st, err := s.loadMFAState(ctx, claims)
	if err != nil || st.enabled {
		return echo.NewHTTPError(http.StatusConflict, "el MFA ya está activo; inicie sesión de nuevo")
	}
	res, err := s.newPendingSecret(ctx, claims, claims.UserID)
	if err != nil {
		s.log.Error("mfa setup en login", zap.Error(err))
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo generar el secreto")
	}
	return c.JSON(http.StatusOK, res)
}

// handleLoginMFAActivate: confirma el código del alta obligatoria y completa el login.
func (s *Service) handleLoginMFAActivate(c *echo.Context) error {
	var payload mfaLoginReq
	if err := c.Bind(&payload); err != nil || payload.MFAToken == "" || payload.Code == "" {
		return echo.NewHTTPError(http.StatusBadRequest, "mfa_token y code requeridos")
	}
	ctx := c.Request().Context()
	claims, err := s.parseMFAToken(payload.MFAToken, true)
	if err != nil {
		return echo.NewHTTPError(http.StatusUnauthorized, "mfa token inválido")
	}
	if !s.allowMFAAttempt(ctx, claims.UserID) {
		return echo.NewHTTPError(http.StatusTooManyRequests, "demasiados intentos; espere antes de volver a intentar")
	}
	if err := s.activatePending(ctx, claims, payload.Code); err != nil {
		var he *echo.HTTPError
		if errors.As(err, &he) {
			return he
		}
		s.log.Error("activar mfa en login", zap.Error(err))
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo activar el MFA")
	}
	s.auditAsync(context.Background(), claims.TenantID, claims.UserID, "user", "", "auth.mfa_enabled", "user", claims.UserID, map[string]interface{}{"ip": c.RealIP(), "en_login": true}, "warning")
	if claims.Role == middleware.RoleSuperAdmin {
		return s.respondPlatformLogin(c, claims.UserID)
	}
	return s.finishTenantLogin(c, claims, map[string]interface{}{"mfa": true, "mfa_alta": true})
}

// ─── Gestión del MFA con sesión iniciada ──────────────────────────────────────

type mfaManageReq struct {
	Password string `json:"password"`
	Code     string `json:"code"`
}

// reauth verifica la contraseña del usuario y, si ya tiene MFA, un código actual.
func (s *Service) reauth(c *echo.Context, claims *middleware.OmniClaims, password, code string) (mfaState, error) {
	ctx := c.Request().Context()
	var hash string
	var st mfaState
	var secret, pending *string
	err := s.db.WithTenant(ctx, claims.TenantID, func(tx pgx.Tx) error {
		return tx.QueryRow(ctx, `
			SELECT password_hash, mfa_enabled, mfa_secret, mfa_pending_secret FROM users
			WHERE id = $1 AND tenant_id = $2 AND deleted_at IS NULL AND status = 'active'
		`, claims.UserID, claims.TenantID).Scan(&hash, &st.enabled, &secret, &pending)
	})
	if err != nil {
		return st, echo.NewHTTPError(http.StatusUnauthorized, "sesión no válida")
	}
	if secret != nil {
		st.secret = *secret
	}
	if !s.allowMFAAttempt(ctx, claims.UserID) {
		return st, echo.NewHTTPError(http.StatusTooManyRequests, "demasiados intentos; espere antes de volver a intentar")
	}
	if password == "" || bcrypt.CompareHashAndPassword([]byte(hash), []byte(password)) != nil {
		s.auditAsync(context.Background(), claims.TenantID, claims.UserID, "user", "", "auth.mfa_reauth_failed", "user", claims.UserID, map[string]interface{}{"ip": c.RealIP()}, "warning")
		return st, echo.NewHTTPError(http.StatusUnauthorized, "contraseña incorrecta")
	}
	if st.enabled && !s.checkCode(ctx, claims, st.secret, code) {
		s.auditAsync(context.Background(), claims.TenantID, claims.UserID, "user", "", "auth.mfa_reauth_failed", "user", claims.UserID, map[string]interface{}{"ip": c.RealIP()}, "warning")
		return st, echo.NewHTTPError(http.StatusUnauthorized, "código MFA actual inválido")
	}
	return st, nil
}

func sessionClaims(c *echo.Context) *middleware.OmniClaims {
	return &middleware.OmniClaims{
		TenantID: middleware.GetTenantID(c),
		UserID:   middleware.GetUserID(c),
		Role:     middleware.GetUserRole(c),
	}
}

// handleMFASetup genera un secreto nuevo (pendiente). Exige contraseña y, si ya hay
// MFA activo, un código actual. El MFA vigente sigue activo hasta confirmar el nuevo.
func (s *Service) handleMFASetup(c *echo.Context) error {
	var payload mfaManageReq
	if err := c.Bind(&payload); err != nil {
		return echo.NewHTTPError(http.StatusBadRequest, "request inválida")
	}
	claims := sessionClaims(c)
	if _, err := s.reauth(c, claims, payload.Password, payload.Code); err != nil {
		return err
	}
	ctx := c.Request().Context()
	var email string
	_ = s.db.WithTenant(ctx, claims.TenantID, func(tx pgx.Tx) error {
		return tx.QueryRow(ctx, `SELECT email FROM users WHERE id = $1 AND tenant_id = $2`, claims.UserID, claims.TenantID).Scan(&email)
	})
	res, err := s.newPendingSecret(ctx, claims, email)
	if err != nil {
		s.log.Error("mfa setup", zap.Error(err))
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo generar el secreto")
	}
	s.auditAsync(context.Background(), claims.TenantID, claims.UserID, "user", "", "auth.mfa_setup_started", "user", claims.UserID, map[string]interface{}{"ip": c.RealIP()}, "info")
	return c.JSON(http.StatusOK, res)
}

// handleMFAEnable confirma el secreto pendiente con un código y lo activa.
func (s *Service) handleMFAEnable(c *echo.Context) error {
	var payload mfaManageReq
	if err := c.Bind(&payload); err != nil || payload.Code == "" {
		return echo.NewHTTPError(http.StatusBadRequest, "code requerido")
	}
	claims := sessionClaims(c)
	ctx := c.Request().Context()
	if !s.allowMFAAttempt(ctx, claims.UserID) {
		return echo.NewHTTPError(http.StatusTooManyRequests, "demasiados intentos; espere antes de volver a intentar")
	}
	if err := s.activatePending(ctx, claims, payload.Code); err != nil {
		var he *echo.HTTPError
		if errors.As(err, &he) {
			return he
		}
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo activar MFA")
	}
	s.auditAsync(context.Background(), claims.TenantID, claims.UserID, "user", "", "auth.mfa_enabled", "user", claims.UserID, map[string]interface{}{"ip": c.RealIP()}, "warning")
	return c.JSON(http.StatusOK, map[string]bool{"mfa_enabled": true})
}

// handleMFADisable desactiva el MFA con contraseña + código actual. Los roles con
// MFA obligatorio no pueden desactivarlo.
func (s *Service) handleMFADisable(c *echo.Context) error {
	var payload mfaManageReq
	if err := c.Bind(&payload); err != nil {
		return echo.NewHTTPError(http.StatusBadRequest, "request inválida")
	}
	claims := sessionClaims(c)
	if s.mfaRequired(claims.Role) {
		return echo.NewHTTPError(http.StatusForbidden, fmt.Sprintf("el rol %s requiere MFA; no se puede desactivar", claims.Role))
	}
	st, err := s.reauth(c, claims, payload.Password, payload.Code)
	if err != nil {
		return err
	}
	if !st.enabled {
		return echo.NewHTTPError(http.StatusBadRequest, "el MFA no está activo")
	}
	ctx := c.Request().Context()
	err = s.db.WithTenant(ctx, claims.TenantID, func(tx pgx.Tx) error {
		_, err := tx.Exec(ctx, `
			UPDATE users SET mfa_enabled = false, mfa_secret = NULL, mfa_pending_secret = NULL
			WHERE id = $1 AND tenant_id = $2
		`, claims.UserID, claims.TenantID)
		return err
	})
	if err != nil {
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo desactivar MFA")
	}
	s.auditAsync(context.Background(), claims.TenantID, claims.UserID, "user", "", "auth.mfa_disabled", "user", claims.UserID, map[string]interface{}{"ip": c.RealIP()}, "critical")
	return c.JSON(http.StatusOK, map[string]bool{"mfa_enabled": false})
}

// ─── Superadmin ───────────────────────────────────────────────────────────────

// handlePlatformLogin: login del superadmin. Con MFA activo exige "code" en la misma
// petición; sin MFA y con MFA obligatorio, devuelve el token de alta.
func (s *Service) handlePlatformLogin(c *echo.Context) error {
	type req struct {
		Email    string `json:"email"`
		Password string `json:"password"`
		Code     string `json:"code"`
	}
	var payload req
	if err := c.Bind(&payload); err != nil {
		return echo.NewHTTPError(http.StatusBadRequest, "request inválida")
	}
	ctx := c.Request().Context()
	fail := func(reason string) error {
		s.log.Warn("intento de login de plataforma fallido",
			zap.String("email_fp", emailFingerprint(payload.Email)),
			zap.String("motivo", reason),
			zap.String("ip", c.RealIP()),
		)
		s.auditAsync(context.Background(), "", "", "system", "", "auth.platform_login_failed", "superadmin", "",
			map[string]interface{}{"ip": c.RealIP(), "motivo": reason, "email_fp": emailFingerprint(payload.Email)}, "warning")
		return echo.NewHTTPError(http.StatusUnauthorized, "credenciales inválidas")
	}
	var id, name, hash string
	err := s.db.WithNoTenant(ctx, func(tx pgx.Tx) error {
		return tx.QueryRow(ctx, `
			SELECT id::text, full_name, password_hash FROM auth_lookup_superadmin($1)
		`, payload.Email).Scan(&id, &name, &hash)
	})
	if err != nil {
		_ = bcrypt.CompareHashAndPassword(dummyBcryptHash, []byte(payload.Password))
		return fail("usuario")
	}
	if bcrypt.CompareHashAndPassword([]byte(hash), []byte(payload.Password)) != nil {
		return fail("password")
	}
	claims := &middleware.OmniClaims{UserID: id, Role: middleware.RoleSuperAdmin}
	st, err := s.loadMFAState(ctx, claims)
	if err != nil {
		s.log.Error("estado MFA superadmin", zap.Error(err))
		return echo.NewHTTPError(http.StatusInternalServerError, "error interno")
	}
	switch {
	case st.enabled:
		if payload.Code == "" {
			return c.JSON(http.StatusUnauthorized, map[string]interface{}{"mfa_required": true, "message": "código MFA requerido"})
		}
		if !s.allowMFAAttempt(ctx, id) {
			return echo.NewHTTPError(http.StatusTooManyRequests, "demasiados intentos; espere antes de volver a intentar")
		}
		if !s.checkCode(ctx, claims, st.secret, payload.Code) {
			return fail("mfa")
		}
	case s.mfaRequired(middleware.RoleSuperAdmin):
		tok, err := s.issueMFAToken(id, "", middleware.RoleSuperAdmin, s.cfg.SuperAdminAudience, "", nil, true)
		if err != nil {
			return echo.NewHTTPError(http.StatusInternalServerError, "error interno")
		}
		return c.JSON(http.StatusOK, LoginResponse{MFASetupRequired: true, MFAToken: tok})
	}
	return s.respondPlatformLogin(c, id)
}

// respondPlatformLogin emite la sesión del superadmin y la audita.
func (s *Service) respondPlatformLogin(c *echo.Context, id string) error {
	ctx := c.Request().Context()
	var name string
	if err := s.db.WithNoTenant(ctx, func(tx pgx.Tx) error {
		return tx.QueryRow(ctx, `SELECT full_name FROM auth_get_superadmin($1)`, id).Scan(&name)
	}); err != nil {
		return echo.NewHTTPError(http.StatusUnauthorized, "sesión no válida")
	}
	token, err := s.issueAccessToken(id, "", middleware.RoleSuperAdmin, s.cfg.SuperAdminAudience, "", nil, false)
	if err != nil {
		return echo.NewHTTPError(http.StatusInternalServerError, "token")
	}
	s.auditAsync(context.Background(), "", "", "system", "", "auth.platform_login", "superadmin", id,
		map[string]interface{}{"ip": c.RealIP()}, "warning")
	return c.JSON(http.StatusOK, LoginResponse{
		AccessToken: token,
		TokenType:   "Bearer",
		ExpiresIn:   int(s.cfg.AccessExpiry.Seconds()),
		User:        UserInfo{ID: id, Name: name, Role: middleware.RoleSuperAdmin, Modules: []string{}},
	})
}
