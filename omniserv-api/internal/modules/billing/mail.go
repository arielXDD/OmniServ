package billing

import (
	"context"
	"mime"
	"net/mail"
	"net/smtp"
	"os"
	"strings"
	"time"
)

// Welcome es el acceso que se entrega una sola vez al dueño.
type Welcome struct {
	To       string
	Business string
	Email    string
	Password string
	Code     string
}

// Mailer envía el correo de bienvenida y los códigos para entrar a "Mi cuenta".
// Nil significa que no hay SMTP.
type Mailer interface {
	SendWelcome(ctx context.Context, w Welcome) error
	SendLoginCode(ctx context.Context, to, code string) error
}

type smtpMailer struct {
	host, port, user, password, from string
}

const crlf = "\r\n"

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
		passwordLine(w.Password),
		"Clave de activación: " + w.Code,
		"",
		"Abre el punto de venta (navegador, Windows o teléfono) y escribe la clave de activación:",
		"queda guardada en ese equipo. Después cada persona entra con su PIN.",
		"Con el correo y la contraseña del negocio entras como dueño cuando lo necesites.",
	}, crlf)
	return m.send(w.To, "Tu acceso a OmniServ", body)
}

func passwordLine(pw string) string {
	if pw == "" {
		return "Contraseña: la que elegiste al pagar."
	}
	return "Contraseña temporal (no se vuelve a mostrar): " + pw
}

func (m *smtpMailer) SendLoginCode(_ context.Context, to, code string) error {
	body := strings.Join([]string{
		"Tu código para entrar a tu cuenta de OmniServ es:",
		"",
		"    " + code,
		"",
		"Vence en 10 minutos y sirve una sola vez.",
		"Si no lo pediste, ignora este correo: nadie puede entrar sin el código.",
	}, crlf)
	return m.send(to, "Tu código de acceso: "+code, body)
}

func (m *smtpMailer) send(to, subject, body string) error {
	// SMTP_FROM puede ser "OmniServ <no-responder@dominio>": el encabezado lleva el nombre,
	// pero el sobre SMTP (MAIL FROM) solo acepta la dirección.
	envelope := m.from
	if a, err := mail.ParseAddress(m.from); err == nil {
		envelope = a.Address
	}
	msg := strings.Join([]string{
		"From: " + m.from,
		"To: " + to,
		"Subject: " + mime.QEncoding.Encode("UTF-8", subject),
		"Date: " + time.Now().Format(time.RFC1123Z),
		"MIME-Version: 1.0",
		"Content-Type: text/plain; charset=UTF-8",
		"Content-Transfer-Encoding: 8bit",
		"",
		body,
	}, crlf)
	var auth smtp.Auth
	if m.user != "" {
		auth = smtp.PlainAuth("", m.user, m.password, m.host)
	}
	return smtp.SendMail(m.host+":"+m.port, auth, envelope, []string{to}, []byte(msg))
}
