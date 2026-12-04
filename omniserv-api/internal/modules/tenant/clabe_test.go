package tenant

import "testing"

func TestCleanAccounts(t *testing.T) {
	got, err := CleanAccounts([]PaymentAccount{
		{CLABE: " 0021 8000 0000 0000 01 ", Name: "  Ana  "}, // cualquier 18 números, sin dígito verificador
		{CLABE: "", Name: ""},                                // renglón vacío: se ignora
		{CLABE: "123456789012345678"},                        // titular opcional
	})
	if err != nil || len(got) != 2 || got[0].CLABE != "002180000000000001" || got[0].Name != "Ana" {
		t.Fatalf("resultado inesperado: %+v %v", got, err)
	}
	for _, bad := range []string{"12345", "12345678901234567a", "1234567890123456789"} {
		if _, err := CleanAccounts([]PaymentAccount{{CLABE: bad}}); err == nil {
			t.Errorf("CLABE %q debió rechazarse", bad)
		}
	}
	if _, err := CleanAccounts(make([]PaymentAccount, 11)); err == nil {
		t.Error("más de 10 cuentas debió rechazarse")
	}
}
