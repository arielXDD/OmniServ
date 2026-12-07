package auth

// D.37: el punto de venta de escritorio (.exe), web y PWA se activa con el código de
// activación, igual que la app de Android:
//
//   POST /auth/terminal/activar   {code, name}
//     → ocupa un lugar del código (activation_claim), da de alta la terminal (tipo pos)
//       y devuelve su id, el negocio y un secreto que solo guarda esa terminal.
//   POST /auth/terminal/personas  {tenant_id, device_id, secret}
//     → quién puede entrar en esa terminal (nombre, rol y si ya tiene PIN).
//   POST /auth/terminal/entrar    {tenant_id, device_id, secret, user_id, pin, audience}
//     → entra con el PIN de la persona; sigue igual que el login (finishLogin): la
//       verificación en dos pasos se pide igual y la sesión queda ligada a la terminal.
//
// El PIN es el mismo que usa el empleado en los teléfonos (Ajustes → Usuarios). El dueño
// que todavía no tiene PIN lo crea aquí solo si la terminal se activó con el código que
// emitió el pago (created_by NULL): ese código lo recibió él al pagar, igual que la
// contraseña temporal. Cinco PIN equivocados bloquean la terminal 5 minutos.

import (
	"context"
	"crypto/rand"
	"crypto/sha256"
	"crypto/subtle"
	"encoding/base64"
	"encoding/hex"
	"errors"
	"net/http"
	"strings"
	"time"

	"github.com/jackc/pgx/v5"
	"github.com/labstack/echo/v5"
	"go.uber.org/zap"
	"golang.org/x/crypto/bcrypt"

	"github.com/ariel/omniserv-api/internal/modules/activation"
)

const (
	terminalPINMaxFails = 5
	terminalPINLock     = 5 * time.Minute
)

var errTerminalCode = errors.New("código de activación inválido")

// EnableTerminalActivation conecta el pepper de los códigos de activación (ACTIVATION_PEPPER).
func (s *Service) EnableTerminalActivation(pepper string) { s.activationPepper = pepper }

func terminalSecretHash(secret string) string {
	h := sha256.Sum256([]byte(secret))
	return hex.EncodeToString(h[:])
}

type terminalPerson struct {
	ID     string `json:"id"`
	Name   string `json:"name"`
	Role   string `json:"role"`
	HasPIN bool   `json:"has_pin"`
}

type terminalInfo struct {
	TenantID   string           `json:"tenant_id"`
	TenantName string           `json:"tenant_name"`
	DeviceID   string           `json:"device_id"`
	Secret     string           `json:"secret,omitempty"`
	People     []terminalPerson `json:"people"`
	// El dueño sin PIN puede crearlo en esta terminal (código emitido por el pago).
	OwnerCanSetPIN bool `json:"owner_can_set_pin"`
}

func (s *Service) terminalPeople(ctx context.Context, tx pgx.Tx, tenantID string) ([]terminalPerson, error) {
	rows, err := tx.Query(ctx, `
		SELECT id::text, full_name, role, pin_hash IS NOT NULL
		FROM users
		WHERE tenant_id = $1 AND deleted_at IS NULL AND status = 'active'
		ORDER BY CASE role WHEN 'owner' THEN 0 WHEN 'admin' THEN 1 ELSE 2 END, full_name
	`, tenantID)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	people := []terminalPerson{}
	for rows.Next() {
		var p terminalPerson
		if err := rows.Scan(&p.ID, &p.Name, &p.Role, &p.HasPIN); err != nil {
			return nil, err
		}
		people = append(people, p)
	}
	return people, rows.Err()
}

// ownerSetupAllowed: la terminal se activó con el código del pago.
func ownerSetupAllowed(ctx context.Context, tx pgx.Tx, tenantID string, codeID *string) (bool, error) {
	if codeID == nil {
		return false, nil
	}
	var fromPayment bool
	err := tx.QueryRow(ctx, `SELECT created_by IS NULL FROM activation_codes WHERE id::text = $1 AND tenant_id = $2`,
		*codeID, tenantID).Scan(&fromPayment)
	if errors.Is(err, pgx.ErrNoRows) {
		return false, nil
	}
	return fromPayment, err
}

// POST /auth/terminal/activar
func (s *Service) handleTerminalActivate(c *echo.Context) error {
	var req struct {
		Code string `json:"code"`
		Name string `json:"name"`
		OS   string `json:"os"`
	}
	if err := c.Bind(&req); err != nil {
		return echo.NewHTTPError(http.StatusBadRequest, "datos inválidos")
	}
	if s.activationPepper == "" {
		return echo.NewHTTPError(http.StatusServiceUnavailable, "la activación con código no está configurada")
	}
	codeHash, err := activation.CodeHash(s.activationPepper, req.Code)
	if err != nil {
		return echo.NewHTTPError(http.StatusBadRequest, "el código debe tener el formato OMNI-XXXX-XXXX-XXXX")
	}
	name := strings.TrimSpace(req.Name)
	if name == "" {
		name = "Caja"
	}
	if len([]rune(name)) > 60 {
		name = string([]rune(name)[:60])
	}
	osInfo := strings.TrimSpace(req.OS)
	if len(osInfo) > 120 {
		osInfo = osInfo[:120]
	}
	buf := make([]byte, 32)
	if _, err := rand.Read(buf); err != nil {
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo activar la terminal")
	}
	secret := base64.RawURLEncoding.EncodeToString(buf)

	ctx := c.Request().Context()
	var out terminalInfo
	err = s.db.WithNoTenant(ctx, func(tx pgx.Tx) error {
		var codeID, template string
		if err := tx.QueryRow(ctx, `
			SELECT activation_code_id::text, tenant_id::text, template FROM activation_claim($1)
		`, codeHash).Scan(&codeID, &out.TenantID, &template); err != nil {
			if errors.Is(err, pgx.ErrNoRows) {
				return errTerminalCode
			}
			return err
		}
		// Desde aquí la transacción opera dentro del negocio del código (RLS).
		if _, err := tx.Exec(ctx, `SELECT set_config('app.tenant_id', $1, true)`, out.TenantID); err != nil {
			return err
		}
		if err := tx.QueryRow(ctx, `SELECT name FROM tenants WHERE id = $1`, out.TenantID).Scan(&out.TenantName); err != nil {
			return err
		}
		if err := tx.QueryRow(ctx, `
			INSERT INTO devices (tenant_id, name, type, status, os_info, app_version, last_seen_at, terminal_secret_hash, activation_code_id)
			VALUES ($1, $2, 'pos', 'active', $3, 'terminal-codigo', now(), $4, $5)
			RETURNING id::text
		`, out.TenantID, name, osInfo, terminalSecretHash(secret), codeID).Scan(&out.DeviceID); err != nil {
			return err
		}
		if _, err := tx.Exec(ctx, `
			INSERT INTO activation_redemptions (tenant_id, activation_code_id, device_id) VALUES ($1, $2, $3)
		`, out.TenantID, codeID, out.DeviceID); err != nil {
			return err
		}
		if _, err := tx.Exec(ctx, `
			INSERT INTO audit_logs (tenant_id, actor_type, device_id, action, resource_type, resource_id, metadata, severity)
			VALUES ($1, 'device', $2, 'activation.terminal_redeemed', 'activation_code', $3, $4, 'warning')
		`, out.TenantID, out.DeviceID, codeID, map[string]interface{}{"ip": c.RealIP(), "template": template, "device_name": name}); err != nil {
			return err
		}
		people, err := s.terminalPeople(ctx, tx, out.TenantID)
		if err != nil {
			return err
		}
		out.People = people
		out.OwnerCanSetPIN, err = ownerSetupAllowed(ctx, tx, out.TenantID, &codeID)
		return err
	})
	if err != nil {
		if errors.Is(err, errTerminalCode) {
			s.log.Warn("SECURITY_ACTIVATION: código de terminal rechazado", zap.String("ip", c.RealIP()))
			return echo.NewHTTPError(http.StatusUnauthorized, "código inválido, vencido o sin lugares disponibles")
		}
		s.log.Error("activar terminal con código", zap.Error(err))
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo activar la terminal")
	}
	out.Secret = secret
	return c.JSON(http.StatusCreated, out)
}

type terminalAuth struct {
	TenantID string `json:"tenant_id"`
	DeviceID string `json:"device_id"`
	Secret   string `json:"secret"`
}

type terminalDevice struct {
	codeID      *string
	failed      int
	lockedUntil *time.Time
}

var errTerminalGone = echo.NewHTTPError(http.StatusUnauthorized, "esta terminal ya no está activada: vuelve a escribir el código de activación")

// loadTerminal valida terminal + secreto dentro del negocio y bloquea la fila.
func loadTerminal(ctx context.Context, tx pgx.Tx, a terminalAuth) (terminalDevice, error) {
	var d terminalDevice
	var hash *string
	var status string
	err := tx.QueryRow(ctx, `
		SELECT status, terminal_secret_hash, activation_code_id::text, pin_failed_attempts, pin_locked_until
		FROM devices WHERE id::text = $1 AND tenant_id::text = $2
		FOR UPDATE
	`, a.DeviceID, a.TenantID).Scan(&status, &hash, &d.codeID, &d.failed, &d.lockedUntil)
	if errors.Is(err, pgx.ErrNoRows) {
		return d, errTerminalGone
	}
	if err != nil {
		return d, err
	}
	if status != "active" || hash == nil ||
		subtle.ConstantTimeCompare([]byte(*hash), []byte(terminalSecretHash(a.Secret))) != 1 {
		return d, errTerminalGone
	}
	return d, nil
}

func validUUIDish(v string) bool { return len(v) == 36 && strings.Count(v, "-") == 4 }

// POST /auth/terminal/personas
func (s *Service) handleTerminalPeople(c *echo.Context) error {
	var req terminalAuth
	if err := c.Bind(&req); err != nil || !validUUIDish(req.TenantID) || !validUUIDish(req.DeviceID) || req.Secret == "" {
		return echo.NewHTTPError(http.StatusBadRequest, "datos inválidos")
	}
	ctx := c.Request().Context()
	out := terminalInfo{TenantID: req.TenantID, DeviceID: req.DeviceID}
	err := s.db.WithTenant(ctx, req.TenantID, func(tx pgx.Tx) error {
		d, err := loadTerminal(ctx, tx, req)
		if err != nil {
			return err
		}
		if err := tx.QueryRow(ctx, `SELECT name FROM tenants WHERE id::text = $1`, req.TenantID).Scan(&out.TenantName); err != nil {
			return err
		}
		if out.People, err = s.terminalPeople(ctx, tx, req.TenantID); err != nil {
			return err
		}
		out.OwnerCanSetPIN, err = ownerSetupAllowed(ctx, tx, req.TenantID, d.codeID)
		return err
	})
	if err != nil {
		var he *echo.HTTPError
		if errors.As(err, &he) {
			return he
		}
		s.log.Error("personas de la terminal", zap.Error(err))
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo leer la terminal")
	}
	return c.JSON(http.StatusOK, out)
}

// POST /auth/terminal/entrar
func (s *Service) handleTerminalEnter(c *echo.Context) error {
	var req struct {
		terminalAuth
		UserID   string `json:"user_id"`
		PIN      string `json:"pin"`
		Audience string `json:"audience"`
	}
	if err := c.Bind(&req); err != nil || !validUUIDish(req.TenantID) || !validUUIDish(req.DeviceID) || req.Secret == "" || !validUUIDish(req.UserID) {
		return echo.NewHTTPError(http.StatusBadRequest, "datos inválidos")
	}
	if !s.isTenantAudience(req.Audience) {
		return echo.NewHTTPError(http.StatusBadRequest, "audience inválida")
	}
	pin := strings.TrimSpace(req.PIN)
	ctx := c.Request().Context()
	var u loginUser
	var failErr error // error que se responde después de guardar el intento fallido
	err := s.db.WithTenant(ctx, req.TenantID, func(tx pgx.Tx) error {
		d, err := loadTerminal(ctx, tx, req.terminalAuth)
		if err != nil {
			return err
		}
		if d.lockedUntil != nil && d.lockedUntil.After(time.Now()) {
			return echo.NewHTTPError(http.StatusTooManyRequests, "demasiados PIN equivocados: espera unos minutos")
		}
		var pinHash *string
		if err := tx.QueryRow(ctx, `
			SELECT u.id::text, u.tenant_id::text, u.full_name, u.role, u.pin_hash, u.mfa_enabled, COALESCE(t.modules, '{}')
			FROM users u JOIN tenants t ON t.id = u.tenant_id
			WHERE u.id::text = $1 AND u.tenant_id::text = $2 AND u.deleted_at IS NULL AND u.status = 'active'
			  AND t.deleted_at IS NULL AND t.status = 'active'
		`, req.UserID, req.TenantID).Scan(&u.ID, &u.TenantID, &u.Name, &u.Role, &pinHash, &u.MFAEnabled, &u.Modules); err != nil {
			if errors.Is(err, pgx.ErrNoRows) {
				return echo.NewHTTPError(http.StatusUnauthorized, "esa persona ya no puede entrar")
			}
			return err
		}
		if pinHash == nil {
			allowed, err := ownerSetupAllowed(ctx, tx, req.TenantID, d.codeID)
			if err != nil {
				return err
			}
			if u.Role != "owner" || !allowed {
				return echo.NewHTTPError(http.StatusConflict, "esta persona todavía no tiene PIN: el dueño se lo pone en Ajustes → Usuarios")
			}
			if msg := validEmployeePIN(pin); msg != "" {
				return echo.NewHTTPError(http.StatusBadRequest, msg)
			}
			h, err := bcrypt.GenerateFromPassword([]byte(pin), employeePINCost)
			if err != nil {
				return err
			}
			if _, err := tx.Exec(ctx, `UPDATE users SET pin_hash = $1, pin_set_at = now() WHERE id = $2 AND tenant_id = $3`,
				string(h), u.ID, u.TenantID); err != nil {
				return err
			}
			s.auditAsync(context.Background(), u.TenantID, u.ID, "user", req.DeviceID, "user.pin_set", "user", u.ID,
				map[string]interface{}{"ip": c.RealIP(), "metodo": "terminal"}, "warning")
		} else if bcrypt.CompareHashAndPassword([]byte(*pinHash), []byte(pin)) != nil {
			failed := d.failed + 1
			if failed >= terminalPINMaxFails {
				_, err = tx.Exec(ctx, `UPDATE devices SET pin_failed_attempts = 0, pin_locked_until = now() + make_interval(secs => $1) WHERE id::text = $2 AND tenant_id::text = $3`,
					int(terminalPINLock.Seconds()), req.DeviceID, req.TenantID)
				failErr = echo.NewHTTPError(http.StatusTooManyRequests, "demasiados PIN equivocados: espera unos minutos")
			} else {
				_, err = tx.Exec(ctx, `UPDATE devices SET pin_failed_attempts = $1 WHERE id::text = $2 AND tenant_id::text = $3`,
					failed, req.DeviceID, req.TenantID)
				failErr = echo.NewHTTPError(http.StatusUnauthorized, "PIN incorrecto")
			}
			return err // se confirma el intento fallido
		}
		_, err = tx.Exec(ctx, `UPDATE devices SET pin_failed_attempts = 0, pin_locked_until = NULL, last_seen_at = now() WHERE id::text = $1 AND tenant_id::text = $2`,
			req.DeviceID, req.TenantID)
		return err
	})
	if err == nil && failErr != nil {
		s.auditAsync(context.Background(), req.TenantID, req.UserID, "user", req.DeviceID, "auth.pin_failed", "user", req.UserID,
			map[string]interface{}{"ip": c.RealIP()}, "warning")
		return failErr
	}
	if err != nil {
		var he *echo.HTTPError
		if errors.As(err, &he) {
			return he
		}
		s.log.Error("entrar con PIN en la terminal", zap.Error(err))
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo entrar")
	}
	return s.finishLogin(c, ctx, u, req.Audience, req.DeviceID, "pin")
}
