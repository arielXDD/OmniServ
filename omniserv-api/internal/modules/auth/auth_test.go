package auth

import (
	"testing"
	"time"

	"golang.org/x/crypto/bcrypt"
)

func TestPinLockoutFor(t *testing.T) {
	cases := map[int]time.Duration{
		0:   0,
		4:   0,
		5:   time.Minute,
		6:   2 * time.Minute,
		7:   4 * time.Minute,
		100: pinMaxLockout,
	}
	for failed, want := range cases {
		if got := pinLockoutFor(failed); got != want {
			t.Errorf("pinLockoutFor(%d) = %v, se esperaba %v", failed, got, want)
		}
	}
}

// El hash dummy debe ser un bcrypt válido de costo 12 para que la comparación
// cueste lo mismo que con un usuario real (anti-enumeración, hallazgo H8).
func TestDummyBcryptHash(t *testing.T) {
	cost, err := bcrypt.Cost(dummyBcryptHash)
	if err != nil {
		t.Fatalf("hash dummy inválido: %v", err)
	}
	if cost != 12 {
		t.Fatalf("costo = %d, se esperaba 12", cost)
	}
	start := time.Now()
	_ = bcrypt.CompareHashAndPassword(dummyBcryptHash, []byte("x"))
	if time.Since(start) < 20*time.Millisecond {
		t.Fatal("la comparación con el hash dummy es demasiado rápida: no hace el trabajo de bcrypt")
	}
}

func TestEmailFingerprintNoContieneEmail(t *testing.T) {
	fp := emailFingerprint("Admin@Demo.com ")
	if fp == "" || fp == "admin@demo.com" || len(fp) != 16 {
		t.Fatalf("huella inesperada: %q", fp)
	}
	if fp != emailFingerprint("admin@demo.com") {
		t.Fatal("la huella debe normalizar mayúsculas y espacios")
	}
}
