package activation

import (
	"crypto/ecdsa"
	"crypto/elliptic"
	"crypto/rand"
	"crypto/rsa"
	"crypto/x509"
	"encoding/base64"
	"strings"
	"testing"
)

func TestValidatePublicKey(t *testing.T) {
	ec, _ := ecdsa.GenerateKey(elliptic.P256(), rand.Reader)
	der, _ := x509.MarshalPKIXPublicKey(&ec.PublicKey)
	if err := validatePublicKey(base64.StdEncoding.EncodeToString(der)); err != nil {
		t.Fatalf("P-256 válida rechazada: %v", err)
	}
	if err := validatePublicKey(""); err != nil {
		t.Fatal("la clave es opcional")
	}
	ec384, _ := ecdsa.GenerateKey(elliptic.P384(), rand.Reader)
	der384, _ := x509.MarshalPKIXPublicKey(&ec384.PublicKey)
	rsaKey, _ := rsa.GenerateKey(rand.Reader, 1024)
	derRSA, _ := x509.MarshalPKIXPublicKey(&rsaKey.PublicKey)
	for name, v := range map[string]string{
		"P-384":     base64.StdEncoding.EncodeToString(der384),
		"RSA":       base64.StdEncoding.EncodeToString(derRSA),
		"basura":    "no-es-base64!!",
		"no es DER": base64.StdEncoding.EncodeToString([]byte("hola")),
	} {
		if err := validatePublicKey(v); err == nil {
			t.Errorf("%s aceptada", name)
		}
	}
}

func TestEffectiveModules(t *testing.T) {
	got := effectiveModules([]string{"inventory", "pos"}, []string{"inventario", "crm"})
	if strings.Join(got, ",") != "inventory" {
		t.Fatalf("intersección = %v", got)
	}
	if got := effectiveModules([]string{"pos"}, nil); len(got) != 0 {
		t.Fatalf("negocio sin módulos debería dar lista vacía: %v", got)
	}
}
