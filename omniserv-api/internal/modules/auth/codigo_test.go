package auth

import (
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"

	"github.com/labstack/echo/v5"
)

func TestCleanLoginEmail(t *testing.T) {
	ok := map[string]string{" Dueño@Ejemplo.TEST ": "dueño@ejemplo.test", "a@b.mx": "a@b.mx"}
	for in, want := range ok {
		got, err := cleanLoginEmail(in)
		if err != nil || got != want {
			t.Fatalf("%q → %q, %v", in, got, err)
		}
	}
	for _, in := range []string{"", "sin-arroba", "Nombre <a@b.mx>", "a@b.mx\nBcc: x@y.z", strings.Repeat("a", 120) + "@b.mx"} {
		if _, err := cleanLoginEmail(in); err == nil {
			t.Fatalf("%q debió rechazarse", in)
		}
	}
}

// El HMAC depende del correo, del código y de la llave: un código de otro correo no sirve.
func TestCodeHash(t *testing.T) {
	a := &Service{codeKey: []byte("pos-codigo:uno")}
	b := &Service{codeKey: []byte("pos-codigo:dos")}
	if a.codeHash("x@y.mx", "123456") != a.codeHash("x@y.mx", "123456") {
		t.Fatal("el hash debe ser estable")
	}
	if a.codeHash("x@y.mx", "123456") == a.codeHash("z@y.mx", "123456") {
		t.Fatal("el correo debe cambiar el hash")
	}
	if a.codeHash("x@y.mx", "123456") == b.codeHash("x@y.mx", "123456") {
		t.Fatal("la llave debe cambiar el hash")
	}
}

func TestSixDigitCode(t *testing.T) {
	for i := 0; i < 200; i++ {
		c, err := sixDigitCode()
		if err != nil || len(c) != 6 || strings.Trim(c, "0123456789") != "" {
			t.Fatalf("código inválido %q (%v)", c, err)
		}
	}
}

// En producción sin SMTP no se generan códigos (nadie podría recibirlos).
func TestPedirCodigoSinCorreoEnProduccion(t *testing.T) {
	s := &Service{codeKey: []byte("k")}
	s.EnableLoginCodes(nil, false)
	e := echo.New()
	req := httptest.NewRequest(http.MethodPost, "/", strings.NewReader(`{"email":"a@b.mx"}`))
	req.Header.Set("Content-Type", "application/json")
	rec := httptest.NewRecorder()
	err := s.handleRequestLoginCode(e.NewContext(req, rec))
	he, ok := err.(*echo.HTTPError)
	if !ok || he.Code != http.StatusServiceUnavailable {
		t.Fatalf("se esperaba 503, llegó %v", err)
	}
}
