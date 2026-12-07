package auth

// Entrar al punto de venta con un código al correo (D.35).
//
// El dueño recibe una contraseña temporal una sola vez al pagar. Si la pierde, con su correo
// pide un código de 6 dígitos y entra (o pone una contraseña nueva). La seguridad es la misma
// que la de recuperar una contraseña por correo; la verificación en dos pasos y la terminal
// vinculada se comprueban igual que en el login con contraseña (finishLogin).
//
// Reglas del código (migración 027): vence en 10 minutos, sirve una vez y se borra al quinto
// intento fallido; solo se guarda su HMAC. Límites por IP y por correo en las rutas.
// Sin SMTP en producción las rutas responden 503; en desarrollo el código vuelve en la
// respuesta (dev_code), igual que "Mi cuenta".

import (
	"context"
	"crypto/hmac"
	"crypto/rand"
	"crypto/sha256"
	"encoding/hex"
	"fmt"
	"math/big"
	"net/http"
	"net/mail"
	"strings"
	"time"

	"github.com/jackc/pgx/v5"
	"github.com/labstack/echo/v5"
	"go.uber.org/zap"
	"golang.org/x/crypto/bcrypt"
)

const (
	loginCodeTTL      = 10 * time.Minute
	passwordMinLength = 8
	passwordMaxLength = 72 // bcrypt ignora lo que pase de 72 bytes
)

// CodeMailer manda el código al correo. Nil: no hay SMTP.
type CodeMailer interface {
	SendLoginCode(ctx context.Context, to, code string) error
}

// EnableLoginCodes conecta el correo (nil sin SMTP) y el modo desarrollo. Va antes de RegisterRoutes.
func (s *Service) EnableLoginCodes(m CodeMailer, development bool) {
	s.codeMail = m
	s.codeDev = development
}

func (s *Service) codeHash(email, code string) string {
	m := hmac.New(sha256.New, s.codeKey)
	m.Write([]byte(email + "|" + code))
	return hex.EncodeToString(m.Sum(nil))
}

func sixDigitCode() (string, error) {
	n, err := rand.Int(rand.Reader, big.NewInt(1_000_000))
	if err != nil {
		return "", err
	}
	return fmt.Sprintf("%06d", n.Int64()), nil
}

// cleanLoginEmail exige una dirección sola ("a@b.com"), en minúsculas.
func cleanLoginEmail(v string) (string, error) {
	email := strings.ToLower(strings.TrimSpace(v))
	addr, err := mail.ParseAddress(email)
	if err != nil || addr.Address != email || len(email) > 120 {
		return "", fmt.Errorf("escribe un correo válido")
	}
	return email, nil
}

// lookupLoginUser busca al usuario activo de un negocio activo (auth_lookup_user, migración 014).
func (s *Service) lookupLoginUser(ctx context.Context, email string) (loginUser, string, error) {
	var u loginUser
	var hash string
	err := s.db.WithNoTenant(ctx, func(tx pgx.Tx) error {
		return tx.QueryRow(ctx, `
			SELECT user_id::text, tenant_id::text, full_name, role, password_hash, modules, mfa_enabled
			FROM auth_lookup_user($1)
		`, email).Scan(&u.ID, &u.TenantID, &u.Name, &u.Role, &hash, &u.Modules, &u.MFAEnabled)
	})
	return u, hash, err
}

type codeRequest struct {
	Email string `json:"email"`
}

// POST /auth/login/codigo/pedir — manda el código. Misma respuesta exista o no el correo.
func (s *Service) handleRequestLoginCode(c *echo.Context) error {
	var req codeRequest
	if err := c.Bind(&req); err != nil {
		return echo.NewHTTPError(http.StatusBadRequest, "datos inválidos")
	}
	email, err := cleanLoginEmail(req.Email)
	if err != nil {
		return echo.NewHTTPError(http.StatusBadRequest, err.Error())
	}
	if s.codeMail == nil && !s.codeDev {
		return echo.NewHTTPError(http.StatusServiceUnavailable, "el envío de correos no está configurado")
	}
	code, err := sixDigitCode()
	if err != nil {
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo enviar el código")
	}
	ctx := c.Request().Context()
	if err := s.db.WithNoTenant(ctx, func(tx pgx.Tx) error {
		_, err := tx.Exec(ctx, `SELECT auth_request_code($1, $2, $3)`,
			email, s.codeHash(email, code), int(loginCodeTTL.Seconds()))
		return err
	}); err != nil {
		s.log.Error("guardar código de acceso", zap.Error(err))
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo enviar el código")
	}
	out := map[string]any{"status": "sent"}
	_, _, lookupErr := s.lookupLoginUser(ctx, email)
	exists := lookupErr == nil
	if s.codeMail != nil {
		// Solo se manda si la cuenta existe; la respuesta es la misma para no revelar correos.
		if exists {
			if err := s.codeMail.SendLoginCode(ctx, email, code); err != nil {
				s.log.Error("enviar código de acceso", zap.Error(err))
				return echo.NewHTTPError(http.StatusBadGateway, "no se pudo enviar el correo; intenta de nuevo")
			}
		}
	} else {
		// Solo desarrollo sin SMTP (producción ya respondió 503 arriba).
		s.log.Info("código de acceso al POS (solo desarrollo)", zap.String("email_fp", emailFingerprint(email)))
		out["dev_code"] = code
	}
	return c.JSON(http.StatusOK, out)
}

// consumeCode valida el código: nil si es correcto (y ya no sirve otra vez).
func (s *Service) consumeCode(ctx context.Context, email, code string) error {
	code = strings.TrimSpace(code)
	if len(code) != 6 {
		return echo.NewHTTPError(http.StatusUnauthorized, "código incorrecto o vencido")
	}
	var status string
	if err := s.db.WithNoTenant(ctx, func(tx pgx.Tx) error {
		return tx.QueryRow(ctx, `SELECT auth_consume_code($1, $2)`, email, s.codeHash(email, code)).Scan(&status)
	}); err != nil {
		s.log.Error("validar código de acceso", zap.Error(err))
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo validar el código")
	}
	switch status {
	case "ok":
		return nil
	case "locked":
		return echo.NewHTTPError(http.StatusTooManyRequests, "demasiados intentos: pide un código nuevo")
	default:
		return echo.NewHTTPError(http.StatusUnauthorized, "código incorrecto o vencido")
	}
}

type codeLoginRequest struct {
	Email    string `json:"email"`
	Code     string `json:"code"`
	Audience string `json:"audience"`
	DeviceID string `json:"device_id,omitempty"`
}

// POST /auth/login/codigo — entra con el código; sigue igual que el login con contraseña.
func (s *Service) handleLoginWithCode(c *echo.Context) error {
	var req codeLoginRequest
	if err := c.Bind(&req); err != nil {
		return echo.NewHTTPError(http.StatusBadRequest, "datos inválidos")
	}
	if !s.isTenantAudience(req.Audience) {
		return echo.NewHTTPError(http.StatusBadRequest, "audience inválida")
	}
	email, err := cleanLoginEmail(req.Email)
	if err != nil {
		return echo.NewHTTPError(http.StatusBadRequest, err.Error())
	}
	ctx := c.Request().Context()
	if err := s.consumeCode(ctx, email, req.Code); err != nil {
		s.log.Warn("código de acceso rechazado", zap.String("email_fp", emailFingerprint(email)), zap.String("ip", c.RealIP()))
		return err
	}
	u, _, err := s.lookupLoginUser(ctx, email)
	if err != nil {
		if err != pgx.ErrNoRows {
			s.log.Error("login con código: buscar usuario", zap.Error(err))
		}
		return echo.NewHTTPError(http.StatusUnauthorized, "código incorrecto o vencido")
	}
	return s.finishLogin(c, ctx, u, req.Audience, req.DeviceID, "codigo")
}

type passwordResetRequest struct {
	Email       string `json:"email"`
	Code        string `json:"code"`
	NewPassword string `json:"new_password"`
}

// POST /auth/password/codigo — pone una contraseña nueva con el código al correo. Sirve para
// "¿Olvidaste tu contraseña?" y para "Cambiar mi contraseña" en Ajustes. Cierra las demás sesiones.
func (s *Service) handlePasswordWithCode(c *echo.Context) error {
	var req passwordResetRequest
	if err := c.Bind(&req); err != nil {
		return echo.NewHTTPError(http.StatusBadRequest, "datos inválidos")
	}
	email, err := cleanLoginEmail(req.Email)
	if err != nil {
		return echo.NewHTTPError(http.StatusBadRequest, err.Error())
	}
	if l := len(req.NewPassword); l < passwordMinLength || l > passwordMaxLength {
		return echo.NewHTTPError(http.StatusBadRequest, fmt.Sprintf("la contraseña debe tener entre %d y %d caracteres", passwordMinLength, passwordMaxLength))
	}
	ctx := c.Request().Context()
	if err := s.consumeCode(ctx, email, req.Code); err != nil {
		return err
	}
	u, _, err := s.lookupLoginUser(ctx, email)
	if err != nil {
		return echo.NewHTTPError(http.StatusUnauthorized, "código incorrecto o vencido")
	}
	hash, err := bcrypt.GenerateFromPassword([]byte(req.NewPassword), 12)
	if err != nil {
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo guardar la contraseña")
	}
	if err := s.db.WithTenant(ctx, u.TenantID, func(tx pgx.Tx) error {
		_, err := tx.Exec(ctx, `UPDATE users SET password_hash = $1, updated_at = now() WHERE id = $2 AND tenant_id = $3`,
			string(hash), u.ID, u.TenantID)
		return err
	}); err != nil {
		s.log.Error("guardar contraseña nueva", zap.Error(err))
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo guardar la contraseña")
	}
	if err := s.revokeUserSessions(ctx, u.TenantID, u.ID, "password_changed"); err != nil {
		s.log.Error("cerrar sesiones tras cambio de contraseña", zap.Error(err))
	}
	s.auditAsync(context.Background(), u.TenantID, u.ID, "user", "", "auth.password_changed",
		"user", u.ID, map[string]interface{}{"ip": c.RealIP(), "metodo": "codigo"}, "warning")
	return c.JSON(http.StatusOK, map[string]string{"status": "ok"})
}
