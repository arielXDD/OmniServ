package salecalc

import (
	"math"
	"testing"
)

func TestValidateInput(t *testing.T) {
	okItems := []ItemInput{{ItemID: "a", Quantity: 1, DiscountPct: 10}}
	okPays := []PaymentInput{{Method: "cash", Amount: 10}}

	cases := []struct {
		name  string
		items []ItemInput
		pays  []PaymentInput
		ok    bool
	}{
		{"válida", okItems, okPays, true},
		{"sin ítems", nil, okPays, false},
		{"cantidad negativa", []ItemInput{{ItemID: "a", Quantity: -3}}, okPays, false},
		{"cantidad cero", []ItemInput{{ItemID: "a", Quantity: 0}}, okPays, false},
		{"cantidad NaN", []ItemInput{{ItemID: "a", Quantity: math.NaN()}}, okPays, false},
		{"cantidad infinita", []ItemInput{{ItemID: "a", Quantity: math.Inf(1)}}, okPays, false},
		{"descuento negativo", []ItemInput{{ItemID: "a", Quantity: 1, DiscountPct: -5}}, okPays, false},
		{"descuento > 100", []ItemInput{{ItemID: "a", Quantity: 1, DiscountPct: 150}}, okPays, false},
		{"sin item_id", []ItemInput{{Quantity: 1}}, okPays, false},
		{"sin pagos", okItems, nil, false},
		{"pago negativo", okItems, []PaymentInput{{Method: "cash", Amount: -10}}, false},
		{"método inválido", okItems, []PaymentInput{{Method: "bitcoin", Amount: 10}}, false},
	}
	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			err := ValidateInput(tc.items, tc.pays)
			if (err == nil) != tc.ok {
				t.Fatalf("err = %v, se esperaba ok=%v", err, tc.ok)
			}
			if err != nil && !IsValidation(err) {
				t.Fatalf("el error debe ser de validación: %v", err)
			}
		})
	}
}

func TestCheckPayments(t *testing.T) {
	if err := CheckPayments(100, []PaymentInput{{Method: "cash", Amount: 60}, {Method: "card", Amount: 40}}); err != nil {
		t.Fatalf("pagos exactos rechazados: %v", err)
	}
	if err := CheckPayments(100, []PaymentInput{{Method: "cash", Amount: 50}}); err == nil {
		t.Fatal("pagos insuficientes aceptados")
	}
}
