package activation

import (
	"regexp"
	"strings"
	"testing"
)

func TestGenerateCode(t *testing.T) {
	re := regexp.MustCompile(`^OMNI-[ABCDEFGHJKMNPQRSTUVWXYZ2-9]{4}-[ABCDEFGHJKMNPQRSTUVWXYZ2-9]{4}-[ABCDEFGHJKMNPQRSTUVWXYZ2-9]{4}$`)
	seen := map[string]bool{}
	counts := map[rune]int{}
	for i := 0; i < 5000; i++ {
		c, err := generateCode()
		if err != nil {
			t.Fatal(err)
		}
		if !re.MatchString(c) {
			t.Fatalf("formato inválido: %s", c)
		}
		if seen[c] {
			t.Fatalf("código repetido: %s", c)
		}
		seen[c] = true
		for _, r := range strings.ReplaceAll(strings.TrimPrefix(c, "OMNI-"), "-", "") {
			counts[r]++
		}
	}
	// 60 000 símbolos / 31 ≈ 1935 por símbolo; con distribución uniforme ninguno se aleja tanto.
	if len(counts) != len(alphabet) {
		t.Fatalf("no aparecieron todos los símbolos: %d", len(counts))
	}
	for r, n := range counts {
		if n < 1600 || n > 2300 {
			t.Errorf("símbolo %c aparece %d veces: distribución sesgada", r, n)
		}
	}
}

func TestNormalizeCode(t *testing.T) {
	ok := map[string]string{
		"OMNI-7KQ4-XM2P-9RTA": "7KQ4XM2P9RTA",
		"omni 7kq4 xm2p 9rta": "7KQ4XM2P9RTA",
		" 7KQ4-XM2P-9RTA ":    "7KQ4XM2P9RTA",
		"OMNI_7KQ4_XM2P_9RTA": "7KQ4XM2P9RTA",
	}
	for in, want := range ok {
		if got, err := normalizeCode(in); err != nil || got != want {
			t.Errorf("normalizeCode(%q) = %q, %v", in, got, err)
		}
	}
	for _, bad := range []string{"", "OMNI-INV-2026", "OMNI-7KQ4-XM2P-9RT0", "OMNI-7KQ4-XM2P-9RTAA", "OMNI-7KQ4-XM2P-9RTI", "'; DROP TABLE x;--"} {
		if _, err := normalizeCode(bad); err == nil {
			t.Errorf("normalizeCode(%q) debería fallar", bad)
		}
	}
}

func TestHashCode(t *testing.T) {
	a := hashCode([]byte("pepper-1"), "7KQ4XM2P9RTA")
	if a == hashCode([]byte("pepper-2"), "7KQ4XM2P9RTA") {
		t.Fatal("el pepper debe cambiar el hash")
	}
	if strings.Contains(a, "7KQ4") || len(a) != 64 {
		t.Fatalf("hash inesperado: %s", a)
	}
}

func TestResolveModules(t *testing.T) {
	tenant := []string{"pos", "inventario", "citas"}
	if got, err := resolveModules(nil, tenant); err != nil || strings.Join(got, ",") != "pos,inventory,agenda" {
		t.Fatalf("por defecto: %v %v", got, err)
	}
	if _, err := resolveModules([]string{"crm"}, tenant); err == nil {
		t.Fatal("se permitió un módulo no contratado")
	}
	if _, err := resolveModules([]string{"superpoderes"}, tenant); err == nil {
		t.Fatal("se permitió un módulo inexistente")
	}
	if got, _ := resolveModules([]string{"caja", "pos"}, tenant); len(got) != 1 {
		t.Fatalf("duplicados no eliminados: %v", got)
	}
	if _, err := resolveModules(nil, nil); err == nil {
		t.Fatal("negocio sin módulos debería fallar")
	}
}
