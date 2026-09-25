package secretbox

import (
	"strings"
	"testing"
)

func TestSealOpen(t *testing.T) {
	b, err := New("clave-de-prueba-con-mas-de-32-caracteres")
	if err != nil {
		t.Fatal(err)
	}
	sealed, err := b.Seal("JBSWY3DPEHPK3PXP", "user-1")
	if err != nil {
		t.Fatal(err)
	}
	if !strings.HasPrefix(sealed, "v1:") || strings.Contains(sealed, "JBSWY3DPEHPK3PXP") {
		t.Fatalf("el valor guardado expone el secreto: %s", sealed)
	}
	pt, legacy, err := b.Open(sealed, "user-1")
	if err != nil || legacy || pt != "JBSWY3DPEHPK3PXP" {
		t.Fatalf("Open = %q legacy=%v err=%v", pt, legacy, err)
	}
	if _, _, err := b.Open(sealed, "user-2"); err == nil {
		t.Fatal("un secreto copiado a otro usuario no debe descifrarse")
	}
	otra, _ := New("otra-clave-de-prueba-con-mas-de-32-caracteres")
	if _, _, err := otra.Open(sealed, "user-1"); err == nil {
		t.Fatal("con otra clave no debe descifrarse")
	}
	s2, _ := b.Seal("JBSWY3DPEHPK3PXP", "user-1")
	if s2 == sealed {
		t.Fatal("el nonce debe ser aleatorio")
	}
}

func TestOpenLegacy(t *testing.T) {
	b, _ := New("k")
	pt, legacy, err := b.Open("SECRETOPLANO", "u")
	if err != nil || !legacy || pt != "SECRETOPLANO" {
		t.Fatalf("legacy: %q %v %v", pt, legacy, err)
	}
	if pt, legacy, _ := b.Open("", "u"); pt != "" || legacy {
		t.Fatal("vacío no es legacy")
	}
	if _, err := New(""); err == nil {
		t.Fatal("clave vacía debe fallar")
	}
}
