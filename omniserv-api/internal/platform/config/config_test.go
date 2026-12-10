package config

import (
	"strings"
	"testing"
)

// prodEnv deja un entorno de producción válido; cada caso rompe una regla.
func prodEnv(t *testing.T) {
	t.Helper()
	for k, v := range map[string]string{
		"APP_ENV":              "production",
		"APP_DOMAIN":           "api.ejemplo.com",
		"DB_USER":              "omniserv",
		"DB_PASSWORD":          "admin-secreto",
		"DB_NAME":              "omniserv",
		"DB_APP_USER":          "omniserv_app",
		"DB_APP_PASSWORD":      "app-secreto",
		"JWT_PRIVATE_KEY_PATH": "priv.pem",
		"JWT_PUBLIC_KEY_PATH":  "pub.pem",
		"APP_ENCRYPT_KEY":      strings.Repeat("k", 32),
		"ACTIVATION_PEPPER":    strings.Repeat("p", 32),
		"TRUSTED_PROXIES":      "172.28.0.10",
		"TLS_CERT_PATH":        "",
		"TLS_KEY_PATH":         "",
		"SUPERADMIN_PASSWORD":  "",
	} {
		t.Setenv(k, v)
	}
}

func TestLoad_Produccion(t *testing.T) {
	cases := []struct {
		name    string
		env     map[string]string
		wantErr string
	}{
		{"válida detrás de Caddy", nil, ""},
		{"válida con TLS directo", map[string]string{"TRUSTED_PROXIES": "", "TLS_CERT_PATH": "c.pem", "TLS_KEY_PATH": "k.pem"}, ""},
		{"sin TLS ni proxy", map[string]string{"TRUSTED_PROXIES": ""}, "TRUSTED_PROXIES"},
		{"proxy inválido", map[string]string{"TRUSTED_PROXIES": "no-es-ip"}, "TRUSTED_PROXIES"},
		{"sin rol de aplicación", map[string]string{"DB_APP_USER": ""}, "DB_APP_USER"},
		{"sin pepper de activación", map[string]string{"ACTIVATION_PEPPER": "corto"}, "ACTIVATION_PEPPER"},
	}
	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			prodEnv(t)
			for k, v := range tc.env {
				t.Setenv(k, v)
			}
			cfg, err := Load()
			if tc.wantErr == "" {
				if err != nil {
					t.Fatalf("error inesperado: %v", err)
				}
				if cfg.Database.User != "omniserv_app" || strings.Contains(cfg.Database.DSN, "admin-secreto") {
					t.Fatalf("la API no usa el rol de aplicación: %s", cfg.Database.User)
				}
				if !strings.Contains(cfg.Database.AdminDSN, "omniserv:") {
					t.Fatalf("AdminDSN inesperado")
				}
				return
			}
			if err == nil || !strings.Contains(err.Error(), tc.wantErr) {
				t.Fatalf("error = %v, se esperaba que mencione %s", err, tc.wantErr)
			}
		})
	}
}

func TestParseIPOrCIDR(t *testing.T) {
	for _, ok := range []string{"172.28.0.10", "10.0.0.0/8", "::1", "fd00::/8"} {
		if _, err := ParseIPOrCIDR(ok); err != nil {
			t.Errorf("%s debería ser válido: %v", ok, err)
		}
	}
	for _, bad := range []string{"", "abc", "10.0.0.0/99"} {
		if _, err := ParseIPOrCIDR(bad); err == nil {
			t.Errorf("%q debería ser inválido", bad)
		}
	}
}

// PWA.8: solo orígenes https exactos; nada de comodines, rutas ni http.
func TestParseOrigins(t *testing.T) {
	got := ParseOrigins(" https://Usuario.github.io/ ,http://malo.com,https://*.github.io,https://x.com/ruta,https://a:b@x.com,, https://pwa.ejemplo.com:8443")
	want := []string{"https://usuario.github.io", "https://pwa.ejemplo.com:8443"}
	if strings.Join(got, "|") != strings.Join(want, "|") {
		t.Fatalf("ParseOrigins = %v, quería %v", got, want)
	}
	if len(ParseOrigins("")) != 0 {
		t.Fatal("vacío debe dar lista vacía")
	}
}
