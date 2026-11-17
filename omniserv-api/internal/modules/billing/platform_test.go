package billing

import "testing"

func TestContentsFromBranding(t *testing.T) {
	// Lo que guarda billing_provision.
	raw := []byte(`{"brand_name":"Taller","services":["caja","agenda"],"scale":"pro","users":6,"branches":2,"vertical":"taller","billing":"monthly"}`)
	pc := contentsFromBranding(raw)
	if pc == nil || pc.ScaleTier != "pro" || pc.Users != 6 || pc.Branches != 2 || pc.VerticalID != "taller" || len(pc.ServiceIDs) != 2 {
		t.Fatalf("plan mal leído: %+v", pc)
	}
	// Negocios sin compra (seed) no tienen plan.
	if contentsFromBranding([]byte(`{"brand_name":"Demo"}`)) != nil {
		t.Fatal("sin nivel no debe haber plan")
	}
	if pc := contentsFromBranding([]byte(`{"scale":"pro","vertical":null}`)); pc == nil || pc.ServiceIDs == nil || pc.VerticalID != "" {
		t.Fatalf("vertical nula o servicios vacíos mal leídos: %+v", pc)
	}
}

func TestPeriodCentsMatchesCheckout(t *testing.T) {
	pc := &PlanContents{Billing: "monthly", ScaleTier: "pro", Users: 6, Branches: 2, ServiceIDs: []string{"caja", "agenda"}}
	q, _ := buildQuote(QuoteInput{Billing: "monthly", ScaleTier: "pro", Users: 6, Branches: 2, ServiceIDs: []string{"caja", "agenda"}})
	got := periodCents(pc)
	if got == nil || *got != q.DueCents {
		t.Fatalf("precio del panel distinto al del checkout: %v vs %d", got, q.DueCents)
	}
	if periodCents(&PlanContents{Billing: "monthly", ScaleTier: "no-existe", Users: 1, Branches: 1}) != nil {
		t.Fatal("un nivel inexistente no debe tener precio")
	}
	if periodCents(nil) != nil {
		t.Fatal("sin plan no hay precio")
	}
}
