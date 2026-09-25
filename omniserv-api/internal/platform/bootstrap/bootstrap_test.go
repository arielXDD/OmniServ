package bootstrap

import "testing"

func TestValidatePassword(t *testing.T) {
	cases := map[string]bool{
		"":                                false,
		"corta1":                          false,
		"SuperAdmin2026!":                 false, // publicada en el repositorio
		"omniserv_app_secure_pw":          false,
		"aaaaaaaaaaaaaaaaaaaa":            false, // repetitiva
		"ababababababababab":              false,
		"frase de paso larga sin numeros": true,
		"Una-clave-larga-2026-okay":       true,
	}
	for pw, ok := range cases {
		if err := ValidatePassword(pw, 12); (err == nil) != ok {
			t.Errorf("ValidatePassword(%q) = %v, se esperaba ok=%v", pw, err, ok)
		}
	}
}

func TestRandomPassword(t *testing.T) {
	a, b := RandomPassword(), RandomPassword()
	if a == b {
		t.Fatal("las contraseñas generadas deben ser distintas")
	}
	if err := ValidatePassword(a, 16); err != nil {
		t.Fatalf("la contraseña generada no es válida: %v", err)
	}
}
