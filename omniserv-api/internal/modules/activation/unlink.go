package activation

import (
	"errors"
	"net/http"

	"github.com/jackc/pgx/v5"
	"github.com/labstack/echo/v5"
	"go.uber.org/zap"

	"github.com/ariel/omniserv-api/internal/platform/middleware"
)

// handleDeviceUnlink: POST /device/unlink {actor_id}
//
// Permite desvincular el teléfono desde el propio teléfono (por ejemplo, para
// activarlo en otro negocio o devolverlo). Solo un dueño o administrador activo
// con PIN, identificado con ese PIN en la app (mismo modelo de confianza que los
// eventos del outbox, M2.2). El dispositivo solo puede desvincularse a sí mismo:
// el id sale de su sesión, nunca del cuerpo. Queda auditado como crítico.
func (s *Service) handleDeviceUnlink(c *echo.Context) error {
	var req struct {
		ActorID string `json:"actor_id"`
	}
	if err := c.Bind(&req); err != nil || req.ActorID == "" {
		return echo.NewHTTPError(http.StatusBadRequest, "actor_id requerido")
	}
	tenantID, deviceID := middleware.GetTenantID(c), middleware.GetDeviceID(c)
	ctx := c.Request().Context()
	var actorName string
	err := s.db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error {
		if err := tx.QueryRow(ctx, `
			SELECT full_name FROM users
			WHERE id::text = $1 AND tenant_id = $2 AND status = 'active' AND deleted_at IS NULL
			  AND pin_hash IS NOT NULL AND role IN ('owner', 'admin')
		`, req.ActorID, tenantID).Scan(&actorName); err != nil {
			if errors.Is(err, pgx.ErrNoRows) {
				return echo.NewHTTPError(http.StatusForbidden, "solo un dueño o administrador con PIN puede desvincular el teléfono")
			}
			return err
		}
		if _, err := tx.Exec(ctx, `
			UPDATE devices SET status = 'revoked', revoked_at = now(),
			       revoke_reason = 'desvinculado desde el teléfono por ' || $3,
			       pairing_code = NULL, pairing_expires_at = NULL, pin_hash = NULL
			WHERE id::text = $1 AND tenant_id = $2 AND status <> 'revoked'
		`, deviceID, tenantID, actorName); err != nil {
			return err
		}
		if _, err := tx.Exec(ctx, `
			UPDATE device_sessions SET revoked_at = now(), revoke_reason = 'unlinked_from_device'
			WHERE device_id::text = $1 AND tenant_id = $2 AND revoked_at IS NULL
		`, deviceID, tenantID); err != nil {
			return err
		}
		_, err := tx.Exec(ctx, `
			INSERT INTO audit_logs (tenant_id, actor_id, actor_type, device_id, action, resource_type, resource_id, metadata, severity)
			VALUES ($1, $2, 'user', $3, 'device.unlinked_from_device', 'device', $3, $4, 'critical')
		`, tenantID, req.ActorID, deviceID, map[string]interface{}{"ip": c.RealIP()})
		return err
	})
	if err != nil {
		if he, ok := err.(*echo.HTTPError); ok {
			return he
		}
		s.log.Error("desvincular desde el teléfono", zap.Error(err))
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo desvincular el teléfono")
	}
	return c.JSON(http.StatusOK, map[string]interface{}{"status": "revoked", "wipe": true})
}
