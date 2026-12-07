package billing

import "testing"

func TestBuildQuoteMatchesWeb(t *testing.T) {
	cases := []struct {
		name string
		in   QuoteInput
		due  int
	}{
		{
			name: "emprendedor mensual",
			in:   QuoteInput{Billing: "monthly", ScaleTier: "emprendedor", Users: 1, Branches: 1},
			due:  28884,
		},
		{
			name: "caja a la carta",
			in:   QuoteInput{Billing: "monthly", ScaleTier: "alacarta", Users: 1, Branches: 1, ServiceIDs: []string{"caja"}},
			due:  40484,
		},
		{
			name: "paquete mostrador",
			in: QuoteInput{
				Billing: "monthly", ScaleTier: "alacarta", Users: 1, Branches: 1,
				VerticalID: "mostrador", ServiceIDs: []string{"caja", "inventario", "reportes"},
			},
			due: 77987,
		},
		{
			name: "emprendedor anual",
			in:   QuoteInput{Billing: "annual", ScaleTier: "emprendedor", Users: 1, Branches: 1},
			due:  294617,
		},
	}
	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			q, ok := buildQuote(tc.in)
			if !ok {
				t.Fatal("la cotización se rechazó")
			}
			if q.DueCents != tc.due {
				t.Fatalf("total = %d, se esperaba %d", q.DueCents, tc.due)
			}
		})
	}
}

func TestBuildQuoteRejectsFreeOrUnknown(t *testing.T) {
	bad := []QuoteInput{
		{Billing: "monthly", ScaleTier: "alacarta", Users: 1, Branches: 1},
		{Billing: "monthly", ScaleTier: "no-existe", Users: 1, Branches: 1, ServiceIDs: []string{"caja"}},
		{Billing: "monthly", ScaleTier: "alacarta", Users: 1, Branches: 1, ServiceIDs: []string{"no-existe"}},
		{Billing: "semanal", ScaleTier: "emprendedor", Users: 1, Branches: 1},
		{Billing: "monthly", ScaleTier: "emprendedor", Users: 0, Branches: 1},
	}
	for i, in := range bad {
		if _, ok := buildQuote(in); ok {
			t.Fatalf("caso %d debió rechazarse", i)
		}
	}
}

func TestCoreModules(t *testing.T) {
	q, ok := buildQuote(QuoteInput{
		Billing: "monthly", ScaleTier: "alacarta", Users: 1, Branches: 1,
		ServiceIDs: []string{"caja", "agenda", "clientes", "inventario"},
	})
	if !ok {
		t.Fatal("cotización rechazada")
	}
	want := []string{"pos", "agenda", "crm", "inventory"}
	if len(q.CoreModules) != len(want) {
		t.Fatalf("módulos %v", q.CoreModules)
	}
	for i := range want {
		if q.CoreModules[i] != want[i] {
			t.Fatalf("módulos %v", q.CoreModules)
		}
	}
	if len(q.WebModules) != 0 {
		t.Fatalf("sin escaparate no hay módulos web: %v", q.WebModules)
	}
}

// El escaparate pagado activa el sitio del negocio, pero no entra al código móvil.
func TestWebModulesEscaparate(t *testing.T) {
	q, ok := buildQuote(QuoteInput{
		Billing: "monthly", ScaleTier: "alacarta", Users: 1, Branches: 1,
		ServiceIDs: []string{"caja", "escaparate"},
	})
	if !ok {
		t.Fatal("cotización rechazada")
	}
	if len(q.WebModules) != 1 || q.WebModules[0] != "escaparate" {
		t.Fatalf("módulos web %v", q.WebModules)
	}
	for _, m := range q.CoreModules {
		if m == "escaparate" {
			t.Fatalf("el escaparate no va al código de activación: %v", q.CoreModules)
		}
	}
}
