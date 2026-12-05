package membership

import "testing"

func TestCatalogPrices(t *testing.T) {
	// Deben coincidir con el cotizador (omniserv-web/src/lib/offerings.ts).
	want := map[string]int{"pos": 349_00, "agenda": 149_00, "crm": 149_00, "inventory": 299_00}
	for _, f := range Catalog {
		if got := PriceCents(f); got != want[f.ID] {
			t.Errorf("%s: precio %d, esperado %d", f.ID, got, want[f.ID])
		}
	}
	if len(Catalog) != len(want) {
		t.Fatalf("catálogo con %d funciones, esperado %d", len(Catalog), len(want))
	}
}

func TestBuildView(t *testing.T) {
	v := BuildView([]string{"pos", "crm"}, map[string]string{"agenda": "req-1", "pos": "ignorada"})
	if len(v.Modules) != 2 || v.Modules[0] != "pos" || v.Modules[1] != "crm" {
		t.Fatalf("módulos = %v", v.Modules)
	}
	if v.ActiveMonthlyCents != 349_00+149_00 {
		t.Errorf("total activo = %d", v.ActiveMonthlyCents)
	}
	for _, f := range v.Features {
		switch f.ID {
		case "agenda":
			if f.Active || f.RequestID != "req-1" {
				t.Errorf("agenda = %+v", f)
			}
		case "pos":
			if !f.Active || f.RequestID != "" {
				t.Errorf("pos activo no debe mostrar solicitud: %+v", f)
			}
		case "inventory":
			if f.Active || f.RequestID != "" {
				t.Errorf("inventory = %+v", f)
			}
		}
	}
}

func TestNormalize(t *testing.T) {
	got := normalize([]string{"caja", "pos", "citas", "clientes", "stock"})
	want := []string{"pos", "agenda", "crm", "inventory"}
	if len(got) != len(want) {
		t.Fatalf("normalize = %v", got)
	}
	for i := range want {
		if got[i] != want[i] {
			t.Fatalf("normalize = %v, esperado %v", got, want)
		}
	}
}

func TestFeatureByID(t *testing.T) {
	if _, ok := FeatureByID("reportes"); ok {
		t.Error("reportes no es una función de la app")
	}
	if f, ok := FeatureByID("agenda"); !ok || f.Service != "agenda" {
		t.Errorf("agenda = %+v, %v", f, ok)
	}
}
