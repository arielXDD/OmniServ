package middleware

import (
	"crypto/rand"
	"crypto/rsa"
	"crypto/x509"
	"encoding/pem"
	"net/http"
	"net/http/httptest"
	"testing"
	"time"

	"github.com/golang-jwt/jwt/v5"
	"github.com/labstack/echo/v5"
	"go.uber.org/zap"
)

const (
	testIssuer   = "omniserv"
	testAdminAud = "omniserv-admin"
)

var testAudiences = []string{"web", "pos", "mobile"}

func newKey(t *testing.T) (*rsa.PrivateKey, []byte) {
	t.Helper()
	k, err := rsa.GenerateKey(rand.Reader, 2048)
	if err != nil {
		t.Fatal(err)
	}
	der, err := x509.MarshalPKIXPublicKey(&k.PublicKey)
	if err != nil {
		t.Fatal(err)
	}
	return k, pem.EncodeToMemory(&pem.Block{Type: "PUBLIC KEY", Bytes: der})
}

func sign(t *testing.T, k *rsa.PrivateKey, method jwt.SigningMethod, c OmniClaims) string {
	t.Helper()
	tok := jwt.NewWithClaims(method, c)
	var key interface{} = k
	if method == jwt.SigningMethodHS256 {
		key = []byte("secreto")
	}
	s, err := tok.SignedString(key)
	if err != nil {
		t.Fatal(err)
	}
	return s
}

func claims(aud, iss, role string, exp time.Duration) OmniClaims {
	now := time.Now()
	return OmniClaims{
		TenantID: "t1", UserID: "u1", Role: role,
		RegisteredClaims: jwt.RegisteredClaims{
			Issuer:    iss,
			Audience:  []string{aud},
			IssuedAt:  jwt.NewNumericDate(now),
			ExpiresAt: jwt.NewNumericDate(now.Add(exp)),
		},
	}
}

func run(t *testing.T, mw echo.MiddlewareFunc, token string) int {
	t.Helper()
	e := echo.New()
	req := httptest.NewRequest(http.MethodGet, "/", nil)
	if token != "" {
		req.Header.Set("Authorization", "Bearer "+token)
	}
	rec := httptest.NewRecorder()
	c := e.NewContext(req, rec)
	err := mw(func(c *echo.Context) error { return c.NoContent(http.StatusOK) })(c)
	if err != nil {
		if he, ok := err.(*echo.HTTPError); ok {
			return he.Code
		}
		return http.StatusInternalServerError
	}
	return rec.Code
}

func TestAuthJWT_Audiencias(t *testing.T) {
	k, pub := newKey(t)
	tenantMW := AuthJWT(pub, testIssuer, testAudiences, testAdminAud, zap.NewNop())
	platformMW := AuthJWT(pub, testIssuer, []string{testAdminAud}, testAdminAud, zap.NewNop())
	deviceMW := AuthJWT(pub, testIssuer, []string{AudienceDevice}, testAdminAud, zap.NewNop())

	cases := []struct {
		name string
		mw   echo.MiddlewareFunc
		tok  string
		want int
	}{
		{"web válido", tenantMW, sign(t, k, jwt.SigningMethodRS256, claims("web", testIssuer, "owner", time.Minute)), 200},
		{"mobile válido", tenantMW, sign(t, k, jwt.SigningMethodRS256, claims("mobile", testIssuer, "cajero", time.Minute)), 200},
		{"local_unlock rechazado", tenantMW, sign(t, k, jwt.SigningMethodRS256, claims("local_unlock", testIssuer, "cajero", time.Minute)), 401},
		{"superadmin en rutas de negocio", tenantMW, sign(t, k, jwt.SigningMethodRS256, claims(testAdminAud, testIssuer, "superadmin", time.Minute)), 401},
		{"audiencia desconocida", tenantMW, sign(t, k, jwt.SigningMethodRS256, claims("otra", testIssuer, "owner", time.Minute)), 401},
		{"emisor ajeno", tenantMW, sign(t, k, jwt.SigningMethodRS256, claims("web", "evil", "owner", time.Minute)), 401},
		{"expirado", tenantMW, sign(t, k, jwt.SigningMethodRS256, claims("web", testIssuer, "owner", -time.Minute)), 401},
		{"HS256 rechazado", tenantMW, sign(t, k, jwt.SigningMethodHS256, claims("web", testIssuer, "owner", time.Minute)), 401},
		{"RS512 rechazado", tenantMW, sign(t, k, jwt.SigningMethodRS512, claims("web", testIssuer, "owner", time.Minute)), 401},
		{"sin token", tenantMW, "", 401},
		{"superadmin en plataforma", platformMW, sign(t, k, jwt.SigningMethodRS256, claims(testAdminAud, testIssuer, "superadmin", time.Minute)), 200},
		{"owner en plataforma", platformMW, sign(t, k, jwt.SigningMethodRS256, claims("web", testIssuer, "owner", time.Minute)), 401},
		{"rol superadmin con aud web", tenantMW, sign(t, k, jwt.SigningMethodRS256, claims("web", testIssuer, "superadmin", time.Minute)), 401},
		{"rol owner con aud admin", platformMW, sign(t, k, jwt.SigningMethodRS256, claims(testAdminAud, testIssuer, "owner", time.Minute)), 401},
		{"token de dispositivo en rutas de negocio", tenantMW, sign(t, k, jwt.SigningMethodRS256, claims(AudienceDevice, testIssuer, RoleDevice, time.Minute)), 401},
		{"rol device con aud web", tenantMW, sign(t, k, jwt.SigningMethodRS256, claims("mobile", testIssuer, RoleDevice, time.Minute)), 401},
		{"licencia usada como token", tenantMW, sign(t, k, jwt.SigningMethodRS256, claims(AudienceLicense, testIssuer, RoleDevice, time.Minute)), 401},
		{"dispositivo en su ruta", deviceMW, sign(t, k, jwt.SigningMethodRS256, claims(AudienceDevice, testIssuer, RoleDevice, time.Minute)), 200},
		{"owner con aud de dispositivo", deviceMW, sign(t, k, jwt.SigningMethodRS256, claims(AudienceDevice, testIssuer, "owner", time.Minute)), 401},
	}
	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			if got := run(t, tc.mw, tc.tok); got != tc.want {
				t.Fatalf("código = %d, se esperaba %d", got, tc.want)
			}
		})
	}
}

func TestAuthJWT_MFAPendiente(t *testing.T) {
	k, pub := newKey(t)
	mw := AuthJWT(pub, testIssuer, testAudiences, testAdminAud, zap.NewNop())
	c := claims("web", testIssuer, "owner", time.Minute)
	c.MFAPending = true
	if got := run(t, mw, sign(t, k, jwt.SigningMethodRS256, c)); got != 401 {
		t.Fatalf("token con MFA pendiente aceptado: %d", got)
	}
}

func TestRequireModule_FailClosed(t *testing.T) {
	e := echo.New()
	mw := RequireModule("pos")
	for _, tc := range []struct {
		mods []string
		want int
	}{
		{nil, 403},
		{[]string{}, 403},
		{[]string{"crm"}, 403},
		{[]string{"caja"}, 200},
	} {
		c := e.NewContext(httptest.NewRequest(http.MethodGet, "/", nil), httptest.NewRecorder())
		c.Set(string(CtxModules), tc.mods)
		err := mw(func(c *echo.Context) error { return c.NoContent(200) })(c)
		got := 200
		if he, ok := err.(*echo.HTTPError); ok {
			got = he.Code
		}
		if got != tc.want {
			t.Fatalf("módulos %v: código %d, se esperaba %d", tc.mods, got, tc.want)
		}
	}
}
