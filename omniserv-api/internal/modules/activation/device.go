package activation

// M1.3: canje del código de activación desde la app móvil y sesión del dispositivo.
// M1.4: licencia firmada (JWS) que la app verifica offline con la clave pública embebida.
//
// Flujo:
//   POST /activation/redeem   (público, rate limit estricto)
//     → consume un lugar del código (activation_claim, atómico), enrola el dispositivo
//       y devuelve access token de dispositivo + refresh token opaco + licencia + manifiesto.
//       Todo en UNA transacción: si algo falla, el lugar del código no se pierde.
//   POST /activation/refresh  (refresh token del dispositivo, rotativo con detección de reuso)
//   GET  /device/license      (renueva la licencia; la app la pide en cada sync)
//   GET  /device/me
//
// El dispositivo NO es un usuario: sus tokens tienen rol "device" y audiencia
// "omniserv-device", que las rutas de negocio rechazan (middleware.AuthJWT).

import (
	"context"
	"crypto/ecdsa"
	"crypto/elliptic"
	"crypto/rand"
	"crypto/rsa"
	"crypto/sha256"
	"crypto/x509"
	"encoding/base64"
	"encoding/hex"
	"errors"
	"net/http"
	"strings"
	"time"

	"github.com/golang-jwt/jwt/v5"
	"github.com/jackc/pgx/v5"
	"github.com/labstack/echo/v5"
	"go.uber.org/zap"

	"github.com/ariel/omniserv-api/internal/modules/tenant"
	"github.com/ariel/omniserv-api/internal/platform/middleware"
)

const (
	deviceRefreshTTL = 90 * 24 * time.Hour
	// La licencia vale 14 días sin conexión (periodo de gracia offline); la app la
	// renueva en cada sincronización.
	licenseTTL = 14 * 24 * time.Hour
	keyID      = "omniserv-key-2026-v1"
)

// Signer firma los tokens de dispositivo y las licencias (misma clave RSA de la API;
// las audiencias los hacen no intercambiables).
type Signer struct {
	Key       *rsa.PrivateKey
	Issuer    string
	AccessTTL time.Duration
}

var errInvalidCode = errors.New("código inválido")

// LicenseClaims es la licencia que la app guarda y verifica offline.
type LicenseClaims struct {
	TenantID   string   `json:"tid"`
	TenantName string   `json:"tname"`
	DeviceID   string   `json:"did"`
	Modules    []string `json:"mods"`
	Plan       string   `json:"plan"`
	GraceDays  int      `json:"grace_days"`
	jwt.RegisteredClaims
}

type deviceInfo struct {
	Name       string `json:"name"`
	Model      string `json:"model"`
	OS         string `json:"os"`
	AppVersion string `json:"app_version"`
}

type redeemReq struct {
	Code            string     `json:"code"`
	DevicePublicKey string     `json:"device_public_key"`
	DeviceInfo      deviceInfo `json:"device_info"`
}

// DeviceSession es la respuesta de redeem y refresh.
type DeviceSession struct {
	DeviceID     string                 `json:"device_id"`
	TenantID     string                 `json:"tenant_id"`
	TenantName   string                 `json:"tenant_name"`
	AccessToken  string                 `json:"access_token"`
	TokenType    string                 `json:"token_type"`
	ExpiresIn    int                    `json:"expires_in_seconds"`
	RefreshToken string                 `json:"refresh_token"`
	License      string                 `json:"license"`
	Modules      []string               `json:"modules"`
	Manifest     map[string]interface{} `json:"manifest"`
}

type tenantSnapshot struct {
	name    string
	plan    string
	modules []string
}

func clip(s string, n int) string {
	s = strings.TrimSpace(s)
	if len(s) > n {
		return s[:n]
	}
	return s
}

func randomToken() string {
	b := make([]byte, 32)
	if _, err := rand.Read(b); err != nil {
		panic("crypto/rand no disponible: " + err.Error())
	}
	return base64.RawURLEncoding.EncodeToString(b)
}

func sha(s string) string {
	h := sha256.Sum256([]byte(s))
	return hex.EncodeToString(h[:])
}

// validatePublicKey acepta una clave pública EC P-256 en SPKI/base64 (opcional).
func validatePublicKey(b64 string) error {
	if b64 == "" {
		return nil
	}
	der, err := base64.StdEncoding.DecodeString(b64)
	if err != nil {
		if der, err = base64.RawURLEncoding.DecodeString(b64); err != nil {
			return errors.New("device_public_key no es base64")
		}
	}
	pk, err := x509.ParsePKIXPublicKey(der)
	if err != nil {
		return errors.New("device_public_key no es una clave SPKI válida")
	}
	ec, ok := pk.(*ecdsa.PublicKey)
	if !ok || ec.Curve != elliptic.P256() {
		return errors.New("device_public_key debe ser EC P-256")
	}
	return nil
}

// effectiveModules: lo que compró el código ∩ lo que el negocio tiene hoy.
func effectiveModules(licensed, tenantMods []string) []string {
	owned := map[string]bool{}
	for _, m := range tenantMods {
		owned[middleware.NormalizeModule(m)] = true
	}
	out := []string{}
	for _, m := range licensed {
		if n := middleware.NormalizeModule(m); owned[n] {
			out = append(out, n)
		}
	}
	return out
}

func manifest(mods []string) map[string]interface{} {
	m := map[string]interface{}{}
	for _, mod := range mods {
		switch mod {
		case "inventory", "pos":
			m[mod] = map[string]interface{}{"version": 1, "data": "/api/v1/device/catalog"}
		default:
			m[mod] = map[string]interface{}{"version": 1}
		}
	}
	return map[string]interface{}{
		"config":  "/api/v1/device/me",
		"license": "/api/v1/device/license",
		"modules": m,
	}
}

// ─── Tokens ───────────────────────────────────────────────────────────────────

func (s *Service) deviceAccessToken(tenantID, deviceID string, mods []string) (string, error) {
	now := time.Now()
	claims := middleware.OmniClaims{
		TenantID: tenantID,
		Role:     middleware.RoleDevice,
		DeviceID: deviceID,
		Modules:  mods,
		RegisteredClaims: jwt.RegisteredClaims{
			Issuer:    s.signer.Issuer,
			Subject:   "device:" + deviceID,
			Audience:  []string{middleware.AudienceDevice},
			IssuedAt:  jwt.NewNumericDate(now),
			ExpiresAt: jwt.NewNumericDate(now.Add(s.signer.AccessTTL)),
		},
	}
	t := jwt.NewWithClaims(jwt.SigningMethodRS256, claims)
	t.Header["kid"] = keyID
	return t.SignedString(s.signer.Key)
}

func (s *Service) license(tenantID, deviceID string, ts tenantSnapshot, mods []string) (string, error) {
	now := time.Now()
	claims := LicenseClaims{
		TenantID:   tenantID,
		TenantName: ts.name,
		DeviceID:   deviceID,
		Modules:    mods,
		Plan:       ts.plan,
		GraceDays:  int(licenseTTL.Hours() / 24),
		RegisteredClaims: jwt.RegisteredClaims{
			Issuer:    s.signer.Issuer,
			Subject:   deviceID,
			Audience:  []string{middleware.AudienceLicense},
			IssuedAt:  jwt.NewNumericDate(now),
			NotBefore: jwt.NewNumericDate(now.Add(-time.Minute)),
			ExpiresAt: jwt.NewNumericDate(now.Add(licenseTTL)),
		},
	}
	t := jwt.NewWithClaims(jwt.SigningMethodRS256, claims)
	t.Header["kid"] = keyID
	t.Header["typ"] = "license+jwt"
	return t.SignedString(s.signer.Key)
}

func (s *Service) sessionResponse(tenantID, deviceID, refresh string, ts tenantSnapshot, mods []string) (*DeviceSession, error) {
	access, err := s.deviceAccessToken(tenantID, deviceID, mods)
	if err != nil {
		return nil, err
	}
	lic, err := s.license(tenantID, deviceID, ts, mods)
	if err != nil {
		return nil, err
	}
	return &DeviceSession{
		DeviceID: deviceID, TenantID: tenantID, TenantName: ts.name,
		AccessToken: access, TokenType: "Bearer", ExpiresIn: int(s.signer.AccessTTL.Seconds()),
		RefreshToken: refresh, License: lic, Modules: mods, Manifest: manifest(mods),
	}, nil
}

// ─── Handlers ─────────────────────────────────────────────────────────────────

func (s *Service) handleRedeem(c *echo.Context) error {
	var req redeemReq
	if err := c.Bind(&req); err != nil {
		return echo.NewHTTPError(http.StatusBadRequest, "request inválida")
	}
	body, err := normalizeCode(req.Code)
	if err != nil {
		return echo.NewHTTPError(http.StatusBadRequest, "el código debe tener el formato OMNI-XXXX-XXXX-XXXX")
	}
	if err := validatePublicKey(req.DevicePublicKey); err != nil {
		return echo.NewHTTPError(http.StatusBadRequest, err.Error())
	}
	info := req.DeviceInfo
	name := clip(info.Name, 60)
	if name == "" {
		name = clip("Teléfono "+info.Model, 60)
	}
	osInfo := clip(strings.TrimSpace(info.Model+" · "+info.OS), 120)
	appVersion := clip(info.AppVersion, 30)
	var pubKey *string
	if req.DevicePublicKey != "" {
		pubKey = &req.DevicePublicKey
	}

	ctx := c.Request().Context()
	refresh := randomToken()
	var tenantID, deviceID, codeID, template string
	var licensed []string
	var ts tenantSnapshot
	err = s.db.WithNoTenant(ctx, func(tx pgx.Tx) error {
		if err := tx.QueryRow(ctx, `
			SELECT activation_code_id::text, tenant_id::text, template, modules FROM activation_claim($1)
		`, hashCode(s.pepper, body)).Scan(&codeID, &tenantID, &template, &licensed); err != nil {
			if errors.Is(err, pgx.ErrNoRows) {
				return errInvalidCode
			}
			return err
		}
		// A partir de aquí la transacción opera dentro del negocio del código (RLS).
		if _, err := tx.Exec(ctx, `SELECT set_config('app.tenant_id', $1, true)`, tenantID); err != nil {
			return err
		}
		if err := tx.QueryRow(ctx, `
			SELECT name, plan, COALESCE(modules, '{}') FROM tenants WHERE id = $1
		`, tenantID).Scan(&ts.name, &ts.plan, &ts.modules); err != nil {
			return err
		}
		if err := tx.QueryRow(ctx, `
			INSERT INTO devices (tenant_id, name, type, status, os_info, app_version, last_seen_at)
			VALUES ($1, $2, 'mobile', 'active', $3, $4, now())
			RETURNING id::text
		`, tenantID, name, osInfo, appVersion).Scan(&deviceID); err != nil {
			return err
		}
		if _, err := tx.Exec(ctx, `
			INSERT INTO activation_redemptions (tenant_id, activation_code_id, device_id) VALUES ($1, $2, $3)
		`, tenantID, codeID, deviceID); err != nil {
			return err
		}
		if _, err := tx.Exec(ctx, `
			INSERT INTO device_sessions (device_id, tenant_id, activation_code_id, modules, refresh_hash, public_key, expires_at)
			VALUES ($1, $2, $3, $4, $5, $6, now() + make_interval(secs => $7))
		`, deviceID, tenantID, codeID, licensed, sha(refresh), pubKey, int64(deviceRefreshTTL.Seconds())); err != nil {
			return err
		}
		_, err := tx.Exec(ctx, `
			INSERT INTO audit_logs (tenant_id, actor_type, device_id, action, resource_type, resource_id, metadata, severity)
			VALUES ($1, 'device', $2, 'activation.redeemed', 'activation_code', $3, $4, 'warning')
		`, tenantID, deviceID, codeID, map[string]interface{}{"ip": c.RealIP(), "template": template, "device_name": name})
		return err
	})
	if err != nil {
		if errors.Is(err, errInvalidCode) {
			s.log.Warn("SECURITY_ACTIVATION: canje de código fallido", zap.String("ip", c.RealIP()))
			return echo.NewHTTPError(http.StatusUnauthorized, "código inválido, vencido o sin lugares disponibles")
		}
		s.log.Error("canjear código de activación", zap.Error(err))
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo activar el dispositivo")
	}

	mods := effectiveModules(licensed, ts.modules)
	res, err := s.sessionResponse(tenantID, deviceID, refresh, ts, mods)
	if err != nil {
		s.log.Error("emitir sesión de dispositivo", zap.Error(err))
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo activar el dispositivo")
	}
	return c.JSON(http.StatusCreated, res)
}

type refreshReq struct {
	RefreshToken string `json:"refresh_token"`
}

func (s *Service) handleDeviceRefresh(c *echo.Context) error {
	var req refreshReq
	if err := c.Bind(&req); err != nil || req.RefreshToken == "" {
		return echo.NewHTTPError(http.StatusBadRequest, "refresh_token requerido")
	}
	ctx := c.Request().Context()
	h := sha(req.RefreshToken)

	var deviceID, tenantID string
	var previous bool
	err := s.db.WithNoTenant(ctx, func(tx pgx.Tx) error {
		return tx.QueryRow(ctx, `SELECT device_id::text, tenant_id::text, is_previous FROM device_session_lookup($1)`, h).
			Scan(&deviceID, &tenantID, &previous)
	})
	if err != nil {
		return echo.NewHTTPError(http.StatusUnauthorized, "sesión de dispositivo inválida")
	}
	if previous {
		// Un refresh ya rotado volvió a usarse: el token se copió. Se corta la sesión.
		_ = s.db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error {
			_, err := tx.Exec(ctx, `
				UPDATE device_sessions SET revoked_at = now(), revoke_reason = 'reuse_detected'
				WHERE device_id = $1 AND revoked_at IS NULL`, deviceID)
			if err == nil {
				_, err = tx.Exec(ctx, `
					INSERT INTO audit_logs (tenant_id, actor_type, device_id, action, resource_type, resource_id, metadata, severity)
					VALUES ($1, 'system', $2, 'device.refresh_reuse_detected', 'device', $2, $3, 'critical')
				`, tenantID, deviceID, map[string]interface{}{"ip": c.RealIP()})
			}
			return err
		})
		s.log.Warn("SECURITY_DEVICE: reuso de refresh de dispositivo", zap.String("device_id", deviceID), zap.String("ip", c.RealIP()))
		return echo.NewHTTPError(http.StatusUnauthorized, "sesión de dispositivo inválida")
	}

	newRefresh := randomToken()
	var licensed []string
	var ts tenantSnapshot
	err = s.db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error {
		var devStatus, tenantStatus string
		var expires time.Time
		var revoked *time.Time
		if err := tx.QueryRow(ctx, `
			SELECT s.modules, s.expires_at, s.revoked_at, d.status, t.status, t.name, t.plan, COALESCE(t.modules, '{}')
			FROM device_sessions s
			JOIN devices d ON d.id = s.device_id
			JOIN tenants t ON t.id = s.tenant_id
			WHERE s.device_id = $1 AND s.tenant_id = $2
			FOR UPDATE OF s
		`, deviceID, tenantID).Scan(&licensed, &expires, &revoked, &devStatus, &tenantStatus, &ts.name, &ts.plan, &ts.modules); err != nil {
			return err
		}
		if revoked != nil || time.Now().After(expires) || devStatus != "active" || tenantStatus != "active" {
			return errDeviceRevoked
		}
		tag, err := tx.Exec(ctx, `
			UPDATE device_sessions
			SET prev_refresh_hash = refresh_hash, refresh_hash = $3, generation = generation + 1,
			    last_refresh_at = now(), expires_at = now() + make_interval(secs => $4)
			WHERE device_id = $1 AND refresh_hash = $2 AND revoked_at IS NULL
		`, deviceID, h, sha(newRefresh), int64(deviceRefreshTTL.Seconds()))
		if err != nil {
			return err
		}
		if tag.RowsAffected() != 1 {
			return errDeviceRevoked
		}
		_, err = tx.Exec(ctx, `UPDATE devices SET last_seen_at = now() WHERE id = $1 AND tenant_id = $2`, deviceID, tenantID)
		return err
	})
	if err != nil {
		if errors.Is(err, errDeviceRevoked) {
			return deviceRevokedResponse(c)
		}
		s.log.Error("refresh de dispositivo", zap.Error(err))
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo renovar la sesión")
	}
	res, err := s.sessionResponse(tenantID, deviceID, newRefresh, ts, effectiveModules(licensed, ts.modules))
	if err != nil {
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo renovar la sesión")
	}
	return c.JSON(http.StatusOK, res)
}

var errDeviceRevoked = errors.New("dispositivo desvinculado")

// deviceRevokedResponse: la app debe borrar sus datos locales (remote wipe, M1.8).
func deviceRevokedResponse(c *echo.Context) error {
	return c.JSON(http.StatusUnauthorized, map[string]interface{}{
		"message": "este dispositivo fue desvinculado o su sesión venció; vuelva a activarlo con un código",
		"wipe":    true,
	})
}

// requireActiveDevice: en cada petición de /device/* se verifica que el dispositivo
// y su sesión sigan activos (la desvinculación tiene efecto inmediato). También deja
// en el contexto los módulos EFECTIVOS de hoy (licencia ∩ negocio), no los del token.
func (s *Service) requireActiveDevice(next echo.HandlerFunc) echo.HandlerFunc {
	return func(c *echo.Context) error {
		ctx := c.Request().Context()
		tenantID, deviceID := middleware.GetTenantID(c), middleware.GetDeviceID(c)
		var licensed, tenantMods []string
		err := s.db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error {
			return tx.QueryRow(ctx, `
				SELECT s.modules, COALESCE(t.modules, '{}')
				FROM devices d JOIN device_sessions s ON s.device_id = d.id
				JOIN tenants t ON t.id = d.tenant_id
				WHERE d.id::text = $1 AND d.tenant_id = $2 AND d.status = 'active'
				  AND s.revoked_at IS NULL AND s.expires_at > now() AND t.status = 'active'
				`, deviceID, tenantID).Scan(&licensed, &tenantMods)
		})
		if errors.Is(err, pgx.ErrNoRows) {
			return deviceRevokedResponse(c)
		}
		if err != nil {
			s.log.Error("verificar dispositivo", zap.Error(err))
			return echo.NewHTTPError(http.StatusInternalServerError, "error interno")
		}
		c.Set(string(middleware.CtxModules), effectiveModules(licensed, tenantMods))
		return next(c)
	}
}

// RequireActiveDevice expone el middleware para otras rutas de dispositivo (sync, M2).
func (s *Service) RequireActiveDevice(next echo.HandlerFunc) echo.HandlerFunc {
	return s.requireActiveDevice(next)
}

// loadDevice lee lo necesario para /device/me y /device/license.
func (s *Service) loadDevice(ctx context.Context, tenantID, deviceID string) (name string, licensed []string, ts tenantSnapshot, err error) {
	err = s.db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error {
		return tx.QueryRow(ctx, `
			SELECT d.name, s.modules, t.name, t.plan, COALESCE(t.modules, '{}')
			FROM devices d JOIN device_sessions s ON s.device_id = d.id JOIN tenants t ON t.id = d.tenant_id
			WHERE d.id::text = $1 AND d.tenant_id = $2
		`, deviceID, tenantID).Scan(&name, &licensed, &ts.name, &ts.plan, &ts.modules)
	})
	return
}

func (s *Service) handleDeviceLicense(c *echo.Context) error {
	tenantID, deviceID := middleware.GetTenantID(c), middleware.GetDeviceID(c)
	_, licensed, ts, err := s.loadDevice(c.Request().Context(), tenantID, deviceID)
	if err != nil {
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo emitir la licencia")
	}
	mods := effectiveModules(licensed, ts.modules)
	lic, err := s.license(tenantID, deviceID, ts, mods)
	if err != nil {
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo emitir la licencia")
	}
	return c.JSON(http.StatusOK, map[string]interface{}{"license": lic, "modules": mods})
}

func (s *Service) handleDeviceMe(c *echo.Context) error {
	tenantID, deviceID := middleware.GetTenantID(c), middleware.GetDeviceID(c)
	name, licensed, ts, err := s.loadDevice(c.Request().Context(), tenantID, deviceID)
	if err != nil {
		return echo.NewHTTPError(http.StatusInternalServerError, "error interno")
	}
	mods := effectiveModules(licensed, ts.modules)
	return c.JSON(http.StatusOK, map[string]interface{}{
		"device_id": deviceID, "device_name": name,
		"tenant_id": tenantID, "tenant_name": ts.name, "plan": ts.plan,
		"modules": mods, "manifest": manifest(mods),
	})
}

// handleDevicePayment: cuentas (CLABE y titular) para el QR de cobro por transferencia.
func (s *Service) handleDevicePayment(c *echo.Context) error {
	tenantID := middleware.GetTenantID(c)
	var accounts []tenant.PaymentAccount
	err := s.db.WithTenant(c.Request().Context(), tenantID, func(tx pgx.Tx) error {
		var e error
		accounts, e = tenant.PaymentAccounts(c.Request().Context(), tx, tenantID)
		return e
	})
	if err != nil {
		s.log.Error("device payment", zap.Error(err))
		return echo.NewHTTPError(http.StatusInternalServerError, "error interno")
	}
	return c.JSON(http.StatusOK, map[string]interface{}{"payment_accounts": accounts})
}
