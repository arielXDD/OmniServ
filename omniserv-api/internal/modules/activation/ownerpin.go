package activation

import (
	"errors"
	"net/http"

	"github.com/jackc/pgx/v5"
	"github.com/labstack/echo/v5"
	"go.uber.org/zap"
	"golang.org/x/crypto/bcrypt"

	"github.com/ariel/omniserv-api/internal/platform/middleware"
)

// handleDeviceOwnerPIN: POST /device/owner-pin {pin}
//
// Mismo camino en todas las apps: el dueño activa con la clave que le dio el pago y
// entra con su PIN. Un teléfono recién activado solo deja entrar a quien ya tiene PIN
// (se valida sin red), así que el dueño que pagó y abre primero el teléfono no podría
// entrar. Esta ruta le deja crear su PIN una sola vez, solo si:
//   - el teléfono se activó con un código del pago (created_by NULL), igual que la
//     terminal de escritorio (D.37), y
//   - el dueño todavía no tiene PIN (después lo cambia en Ajustes → Usuarios).
//
// Luego la app sincroniza y el PIN llega con los empleados.
func (s *Service) handleDeviceOwnerPIN(c *echo.Context) error {
	var req struct {
		PIN string `json:"pin"`
	}
	if err := c.Bind(&req); err != nil {
		return echo.NewHTTPError(http.StatusBadRequest, "datos inválidos")
	}
	if msg := validOwnerPIN(req.PIN); msg != "" {
		return echo.NewHTTPError(http.StatusBadRequest, msg)
	}
	hash, err := bcrypt.GenerateFromPassword([]byte(req.PIN), 10)
	if err != nil {
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo guardar el PIN")
	}
	tenantID, deviceID := middleware.GetTenantID(c), middleware.GetDeviceID(c)
	ctx := c.Request().Context()
	var ownerName string
	err = s.db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error {
		var fromPayment bool
		err := tx.QueryRow(ctx, `
			SELECT bool_or(ac.created_by IS NULL)
			FROM activation_redemptions r
			JOIN activation_codes ac ON ac.id = r.activation_code_id AND ac.tenant_id = r.tenant_id
			WHERE r.device_id::text = $1 AND r.tenant_id = $2
		`, deviceID, tenantID).Scan(&fromPayment)
		if err != nil && !errors.Is(err, pgx.ErrNoRows) {
			return err
		}
		if !fromPayment {
			return echo.NewHTTPError(http.StatusForbidden, "este teléfono no se activó con la clave del pago: el dueño pone los PIN en Ajustes → Usuarios")
		}
		var ownerID string
		var hasPIN bool
		err = tx.QueryRow(ctx, `
			SELECT id::text, full_name, pin_hash IS NOT NULL FROM users
			WHERE tenant_id = $1 AND role = 'owner' AND status = 'active' AND deleted_at IS NULL
			ORDER BY created_at LIMIT 1
			FOR UPDATE
		`, tenantID).Scan(&ownerID, &ownerName, &hasPIN)
		if errors.Is(err, pgx.ErrNoRows) {
			return echo.NewHTTPError(http.StatusNotFound, "el negocio no tiene dueño activo")
		}
		if err != nil {
			return err
		}
		if hasPIN {
			return echo.NewHTTPError(http.StatusConflict, "el dueño ya tiene PIN: sincroniza y entra con él")
		}
		if _, err := tx.Exec(ctx, `UPDATE users SET pin_hash = $1, pin_set_at = now() WHERE id::text = $2 AND tenant_id = $3`,
			string(hash), ownerID, tenantID); err != nil {
			return err
		}
		_, err = tx.Exec(ctx, `
			INSERT INTO audit_logs (tenant_id, actor_id, actor_type, device_id, action, resource_type, resource_id, metadata, severity)
			VALUES ($1, $2, 'user', $3, 'user.pin_created_on_device', 'user', $2, $4, 'warning')
		`, tenantID, ownerID, deviceID, map[string]interface{}{"ip": c.RealIP()})
		return err
	})
	if err != nil {
		if he, ok := err.(*echo.HTTPError); ok {
			return he
		}
		s.log.Error("crear PIN del dueño desde el teléfono", zap.Error(err))
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo guardar el PIN")
	}
	return c.JSON(http.StatusOK, map[string]interface{}{"status": "ok", "name": ownerName})
}

// validOwnerPIN: mismas reglas que el PIN de empleados (auth.validEmployeePIN).
func validOwnerPIN(pin string) string {
	if len(pin) < 4 || len(pin) > 8 {
		return "el PIN debe tener entre 4 y 8 dígitos"
	}
	for _, r := range pin {
		if r < '0' || r > '9' {
			return "el PIN solo puede tener dígitos"
		}
	}
	same, up, down := true, true, true
	for i := 1; i < len(pin); i++ {
		d := int(pin[i]) - int(pin[i-1])
		same = same && d == 0
		up = up && (d == 1 || d == -9)
		down = down && (d == -1 || d == 9)
	}
	if same || up || down {
		return "PIN demasiado fácil (evita 1234, 0000 y similares)"
	}
	return ""
}
