package auth

// M2.4: PIN por empleado para los teléfonos activados con código.
//
// El teléfono activado no tiene usuario: cada empleado se identifica en él con su
// PIN, que se verifica SIN red contra el hash descargado (GET /device/sync/pull).
// Por eso el hash sale del servidor: bcrypt costo 10 (verificable en el teléfono
// en ~1 s) y la base local del teléfono está cifrada (M2.1). Un PIN corto no
// resiste un ataque offline si alguien extrae el hash; la defensa es que nunca
// esté en claro fuera del servidor ni del SQLCipher del teléfono, el bloqueo por
// intentos en la app y que cambiarlo o quitarlo aquí se propaga en el siguiente sync.

import (
	"context"
	"net/http"
	"strings"

	"github.com/jackc/pgx/v5"
	"github.com/labstack/echo/v5"
	"go.uber.org/zap"
	"golang.org/x/crypto/bcrypt"

	"github.com/ariel/omniserv-api/internal/platform/middleware"
)

const employeePINCost = 10

// weakPIN rechaza PINs triviales: todos iguales o secuencias ascendentes/descendentes.
func weakPIN(pin string) bool {
	same, up, down := true, true, true
	for i := 1; i < len(pin); i++ {
		d := int(pin[i]) - int(pin[i-1])
		same = same && d == 0
		up = up && (d == 1 || d == -9)
		down = down && (d == -1 || d == 9)
	}
	return same || up || down
}

func validEmployeePIN(pin string) string {
	if len(pin) < 4 || len(pin) > 8 {
		return "el PIN debe tener entre 4 y 8 dígitos"
	}
	for _, r := range pin {
		if r < '0' || r > '9' {
			return "el PIN solo puede tener dígitos"
		}
	}
	if weakPIN(pin) {
		return "PIN demasiado fácil (evita 1234, 0000 y similares)"
	}
	return ""
}

// targetForPIN carga al empleado y aplica la regla de roles: un admin no puede
// tocar el PIN de un owner.
func (s *Service) targetForPIN(ctx context.Context, tx pgx.Tx, tenantID, userID, actorRole string, requireActive bool) error {
	var role, status string
	if err := tx.QueryRow(ctx, `
		SELECT role, status FROM users
		WHERE id::text = $1 AND tenant_id = $2 AND deleted_at IS NULL
		FOR UPDATE
	`, userID, tenantID).Scan(&role, &status); err != nil {
		if err == pgx.ErrNoRows {
			return echo.NewHTTPError(http.StatusNotFound, "usuario no encontrado")
		}
		return err
	}
	if role == "owner" && actorRole != "owner" {
		return echo.NewHTTPError(http.StatusForbidden, "solo un owner puede cambiar el PIN de un owner")
	}
	if requireActive && status != "active" {
		return echo.NewHTTPError(http.StatusConflict, "el usuario no está activo")
	}
	return nil
}

// handleSetUserPIN: PUT /users/:id/pin {pin} (owner/admin).
func (s *Service) handleSetUserPIN(c *echo.Context) error {
	tenantID, actorID, id := middleware.GetTenantID(c), middleware.GetUserID(c), c.Param("id")
	var req struct {
		PIN string `json:"pin"`
	}
	if err := c.Bind(&req); err != nil {
		return echo.NewHTTPError(http.StatusBadRequest, "request inválida")
	}
	req.PIN = strings.TrimSpace(req.PIN)
	if msg := validEmployeePIN(req.PIN); msg != "" {
		return echo.NewHTTPError(http.StatusBadRequest, msg)
	}
	hash, err := bcrypt.GenerateFromPassword([]byte(req.PIN), employeePINCost)
	if err != nil {
		return echo.NewHTTPError(http.StatusInternalServerError, "error interno")
	}
	ctx := c.Request().Context()
	err = s.db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error {
		if err := s.targetForPIN(ctx, tx, tenantID, id, middleware.GetUserRole(c), true); err != nil {
			return err
		}
		_, err := tx.Exec(ctx, `UPDATE users SET pin_hash = $1, pin_set_at = now() WHERE id::text = $2 AND tenant_id = $3`,
			string(hash), id, tenantID)
		return err
	})
	if err != nil {
		if he, ok := err.(*echo.HTTPError); ok {
			return he
		}
		s.log.Error("guardar PIN de empleado", zap.Error(err))
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo guardar el PIN")
	}
	s.auditAsync(context.Background(), tenantID, actorID, "user", "", "user.pin_set", "user", id, nil, "warning")
	return c.JSON(http.StatusOK, map[string]bool{"has_pin": true})
}

// handleDeleteUserPIN: DELETE /users/:id/pin (owner/admin). El empleado deja de
// poder entrar en los teléfonos tras su siguiente sincronización.
func (s *Service) handleDeleteUserPIN(c *echo.Context) error {
	tenantID, actorID, id := middleware.GetTenantID(c), middleware.GetUserID(c), c.Param("id")
	ctx := c.Request().Context()
	err := s.db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error {
		if err := s.targetForPIN(ctx, tx, tenantID, id, middleware.GetUserRole(c), false); err != nil {
			return err
		}
		_, err := tx.Exec(ctx, `UPDATE users SET pin_hash = NULL, pin_set_at = NULL WHERE id::text = $1 AND tenant_id = $2`, id, tenantID)
		return err
	})
	if err != nil {
		if he, ok := err.(*echo.HTTPError); ok {
			return he
		}
		s.log.Error("quitar PIN de empleado", zap.Error(err))
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo quitar el PIN")
	}
	s.auditAsync(context.Background(), tenantID, actorID, "user", "", "user.pin_removed", "user", id, nil, "warning")
	return c.JSON(http.StatusOK, map[string]bool{"has_pin": false})
}
