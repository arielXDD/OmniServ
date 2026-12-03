package billing

import (
	"net/http"
	"net/http/httptest"
	"testing"

	"github.com/labstack/echo/v5"
)

func TestCleanEmail(t *testing.T) {
	for _, ok := range []string{"a@b.com", "  Ana@Demo.MX "} {
		if _, err := cleanEmail(ok); err != nil {
			t.Errorf("%q debería ser válido: %v", ok, err)
		}
	}
	for _, bad := range []string{"", "ana", "Ana <a@b.com>", "a@b.com\r\nBcc: x@y.com", "a@localhost"} {
		if _, err := cleanEmail(bad); err == nil {
			t.Errorf("%q debería rechazarse", bad)
		}
	}
}

func TestCleanName(t *testing.T) {
	if n, err := cleanName("  Ana   María "); err != nil || n != "Ana María" {
		t.Fatalf("got %q %v", n, err)
	}
	for _, bad := range []string{"A", "<script>", "Ana\x00", string(make([]rune, 81))} {
		if _, err := cleanName(bad); err == nil {
			t.Errorf("%q debería rechazarse", bad)
		}
	}
}

func TestSixDigitsAndHash(t *testing.T) {
	a := NewAccount(AccountOptions{Pepper: "p"})
	for i := 0; i < 50; i++ {
		c, err := sixDigits()
		if err != nil || len(c) != 6 {
			t.Fatalf("código %q %v", c, err)
		}
	}
	if a.codeHash("a@b.com", "123456") == a.codeHash("c@d.com", "123456") {
		t.Fatal("el hash debe depender del correo")
	}
	if NewAccount(AccountOptions{Pepper: "q"}).codeHash("a@b.com", "1") == a.codeHash("a@b.com", "1") {
		t.Fatal("el hash debe depender del pepper")
	}
}

func TestSameOrigin(t *testing.T) {
	a := NewAccount(AccountOptions{PublicURL: "https://www.omniserv.mx/"})
	h := a.sameOrigin(func(c *echo.Context) error { return c.NoContent(http.StatusNoContent) })
	cases := map[string]int{"": 204, "https://www.omniserv.mx": 204, "https://malo.com": 403, "http://localhost:5173": 403}
	for origin, want := range cases {
		req := httptest.NewRequest(http.MethodPost, "/", nil)
		if origin != "" {
			req.Header.Set("Origin", origin)
		}
		rec := httptest.NewRecorder()
		err := h(echo.New().NewContext(req, rec))
		got := rec.Code
		if he, ok := err.(*echo.HTTPError); ok {
			got = he.Code
		}
		if got != want {
			t.Errorf("origen %q: %d, se esperaba %d", origin, got, want)
		}
	}
}
