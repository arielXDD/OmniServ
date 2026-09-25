package server

import (
	"net/http/httptest"
	"testing"
)

func TestIPExtractor(t *testing.T) {
	cases := []struct {
		name    string
		trusted []string
		remote  string
		xff     string
		want    string
	}{
		{"sin proxies: X-Forwarded-For ignorado", nil, "203.0.113.7:5000", "1.2.3.4", "203.0.113.7"},
		{"sin proxies: X-Real-IP ignorado", nil, "203.0.113.7:5000", "", "203.0.113.7"},
		{"proxy de confianza: se usa el cliente", []string{"172.28.0.10"}, "172.28.0.10:4000", "198.51.100.9", "198.51.100.9"},
		{"proxy de confianza con cadena falseada", []string{"172.28.0.10"}, "172.28.0.10:4000", "1.2.3.4, 198.51.100.9", "198.51.100.9"},
		{"conexión que no es el proxy: header ignorado", []string{"172.28.0.10"}, "172.28.0.99:4000", "1.2.3.4", "172.28.0.99"},
		{"CIDR de confianza", []string{"10.0.0.0/24"}, "10.0.0.5:4000", "198.51.100.9", "198.51.100.9"},
		{"loopback no es de confianza por defecto", []string{"172.28.0.10"}, "127.0.0.1:4000", "1.2.3.4", "127.0.0.1"},
	}
	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			req := httptest.NewRequest("GET", "/", nil)
			req.RemoteAddr = tc.remote
			if tc.xff != "" {
				req.Header.Set("X-Forwarded-For", tc.xff)
			}
			req.Header.Set("X-Real-IP", "9.9.9.9")
			if got := IPExtractor(tc.trusted)(req); got != tc.want {
				t.Fatalf("IP = %s, se esperaba %s", got, tc.want)
			}
		})
	}
}
