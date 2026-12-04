package tenant

import "testing"

func TestValidCLABE(t *testing.T) {
	cases := map[string]bool{
		"002010077777777771": true,  // ejemplo público de Banxico
		"002010077777777772": false, // dígito verificador mal
		"00201007777777777":  false, // 17 dígitos
		"00201007777777777a": false,
		"032180000118359719": true,
	}
	for in, want := range cases {
		if got := ValidCLABE(in); got != want {
			t.Errorf("ValidCLABE(%q) = %v, quería %v", in, got, want)
		}
	}
}
