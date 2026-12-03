package billing

import "testing"

func TestCleanLabel(t *testing.T) {
	cases := map[string]string{
		"Tienda Lupita":        "tiendalupita",
		"www.Panadería.com":    "panaderia",
		"https://mi-taller.mx": "mi-taller",
		"Señor_Café":           "senorcafe",
	}
	for in, want := range cases {
		got, ok := cleanLabel(in)
		if !ok || got != want {
			t.Errorf("%q → %q %v, se esperaba %q", in, got, ok, want)
		}
	}
	for _, bad := range []string{"", "-malo", "malo-", "a@b", "<script>", string(make([]byte, 70))} {
		if _, ok := cleanLabel(bad); ok {
			t.Errorf("%q debería rechazarse", bad)
		}
	}
}

func TestCleanHost(t *testing.T) {
	for in, want := range map[string]string{
		"MiTienda.com.mx":                "mitienda.com.mx",
		"https://www.mitienda.mx/inicio": "mitienda.mx",
		"tienda.shop.":                   "tienda.shop",
	} {
		if got, ok := cleanHost(in); !ok || got != want {
			t.Errorf("%q → %q %v", in, got, ok)
		}
	}
	for _, bad := range []string{"localhost", "mitienda", "a..com", "x.c0m", "evil.com\r\nHost: x", "-a.com"} {
		if _, ok := cleanHost(bad); ok {
			t.Errorf("%q debería rechazarse", bad)
		}
	}
}

func TestOfferFor(t *testing.T) {
	if o, ok := offerFor("x.com.mx"); !ok || o.TLD != "com.mx" {
		t.Fatalf("x.com.mx → %+v", o)
	}
	if o, ok := offerFor("x.mx"); !ok || o.TLD != "mx" {
		t.Fatalf("x.mx → %+v", o)
	}
	if _, ok := offerFor("x.io"); ok {
		t.Fatal(".io no se ofrece")
	}
}

func TestWhoisStatus(t *testing.T) {
	if whoisStatus("No_Se_Encontro_El_Objeto/Object_Not_Found\n", "a.mx") != "disponible" {
		t.Fatal("libre")
	}
	if whoisStatus("\nDomain Name:       google.com.mx\nCreated On: 2003", "google.com.mx") != "ocupado" {
		t.Fatal("ocupado")
	}
	if whoisStatus("Limite de consultas excedido", "a.mx") != "desconocido" {
		t.Fatal("desconocido")
	}
}
