package billing

import (
	"context"
	"net/smtp"
	"os"
	"strings"
)

// Welcome es el acceso que se entrega una sola vez al dueño.
type Welcome struct {
	To       string
	Business string
	Email    string
	Password string
	Code     string
}

// Mailer envía el correo de bienvenida. Nil significa que no hay SMTP.
type Mailer interface {
	SendWelcome(ctx context.Context, w Welcome) error
}

type smtpMailer struct {
	host, port, user, password, from string
}

// MailerFromEnv usa SMTP_HOST, SMTP_PORT, SMTP_USER, SMTP_PASSWORD y SMTP_FROM.
// Si SMTP_HOST está vacío, devuelve nil y las credenciales solo salen en el navegador.
func MailerFromEnv() Mailer { return mailerFromEnv() }

func mailerFromEnv() Mailer {
	host := os.Getenv("SMTP_HOST")
	if host == "" {
		return nil
	}
	port := os.Getenv("SMTP_PORT")
	if port == "" {
		port = "587"
	}
	from := os.Getenv("SMTP_FROM")
	if from == "" {
		from = os.Getenv("SMTP_USER")
	}
	return &smtpMailer{
		host: host, port: port,
		user: os.Getenv("SMTP_USER"), password: os.Getenv("SMTP_PASSWORD"),
		from: from,
	}
}

func (m *smtpMailer) SendWelcome(_ context.Context, w Welcome) error {
	body := strings.Join([]string{
		"Tu negocio ya está activo en OmniServ.",
		"",
		"Negocio: " + w.Business,
		"Correo: " + w.Email,
		"Contraseña temporal: " + w.Password,
		"Código de activación de la app: " + w.Code,
		"",
		"Entra al punto de venta con el correo y la contraseña.",
		"La primera vez, si tu rol lo pide, activa la verificación en dos pasos.",
		"En el teléfono, abre la app e ingresa el código de activación.",
		"",
		"Esta contraseña no se vuelve a mostrar.",
	}, "\r\n")
	msg := strings.Join([]string{
		"From: " + m.from,
		"To: " + w.To,
		"Subject: Tu acceso a OmniServ",
		"MIME-Version: 1.0",
		"Content-Type: text/plain; charset=UTF-8",
		"",
		body,
	}, "\r\n")
	var auth smtp.Auth
	if m.user != "" {
		auth = smtp.PlainAuth("", m.user, m.password, m.host)
	}
	return smtp.SendMail(m.host+":"+m.port, auth, m.from, []string{w.To}, []byte(msg))
}
