// Package salecalc concentra la validación y el cálculo de una venta.
// Lo usan tanto la venta online (POST /pos/sales) como la offline (evento sale.create
// de /sync/batch), para que las dos rutas apliquen exactamente las mismas reglas
// (hallazgo H5 de la auditoría).
package salecalc

import (
	"context"
	"errors"
	"fmt"
	"math"

	"github.com/jackc/pgx/v5"
)

// Límites de sanidad de una venta.
const (
	MaxItems         = 500
	MaxPayments      = 20
	MaxQuantity      = 100000
	MaxPaymentAmt    = 100000000
	paymentTolerance = 0.01
)

// Métodos de pago aceptados (mismos valores que el CHECK de sale_payments, sin "mixed":
// una venta con varios métodos se registra como varios pagos).
var validMethods = map[string]bool{"cash": true, "card": true, "transfer": true, "voucher": true}

// ItemInput es una línea tal como la manda el cliente.
type ItemInput struct {
	ItemID      string
	Quantity    float64
	DiscountPct float64
}

// PaymentInput es un pago tal como lo manda el cliente.
type PaymentInput struct {
	Method    string
	Amount    float64
	Reference string
}

// Line es una línea ya recalculada con los precios del servidor.
type Line struct {
	ItemID      string
	ItemName    string
	UnitPrice   float64
	Quantity    float64
	DiscountPct float64
	TaxRatePct  float64
	LineTotal   float64
}

// Result es la venta recalculada por el servidor.
type Result struct {
	Lines    []Line
	Subtotal float64
	TaxTotal float64
	Total    float64
}

// ValidationError indica datos inválidos enviados por el cliente (se responde 4xx).
type ValidationError struct{ Msg string }

func (e *ValidationError) Error() string { return e.Msg }

func invalid(format string, args ...interface{}) error {
	return &ValidationError{Msg: fmt.Sprintf(format, args...)}
}

// ItemNotFoundError indica un ítem inexistente o inactivo en el catálogo del tenant.
// La sincronización offline lo usa para poner la venta en cuarentena.
type ItemNotFoundError struct{ ItemID string }

func (e *ItemNotFoundError) Error() string {
	return fmt.Sprintf("ítem %s no encontrado o inactivo", e.ItemID)
}

// IsValidation indica si err es un error de datos del cliente.
func IsValidation(err error) bool {
	var ve *ValidationError
	var nf *ItemNotFoundError
	return errors.As(err, &ve) || errors.As(err, &nf)
}

func finite(f float64) bool { return !math.IsNaN(f) && !math.IsInf(f, 0) }

// ValidateInput hace las comprobaciones que no necesitan base de datos:
// cantidades > 0, descuentos entre 0 y 100, pagos positivos y métodos válidos.
func ValidateInput(items []ItemInput, payments []PaymentInput) error {
	if len(items) == 0 {
		return invalid("la venta debe tener al menos un ítem")
	}
	if len(items) > MaxItems {
		return invalid("la venta excede el máximo de %d ítems", MaxItems)
	}
	for i, it := range items {
		if it.ItemID == "" {
			return invalid("ítem %d sin item_id", i+1)
		}
		if !finite(it.Quantity) || it.Quantity <= 0 || it.Quantity > MaxQuantity {
			return invalid("cantidad inválida en el ítem %d: debe ser mayor que 0", i+1)
		}
		if !finite(it.DiscountPct) || it.DiscountPct < 0 || it.DiscountPct > 100 {
			return invalid("descuento inválido en el ítem %d: debe estar entre 0 y 100", i+1)
		}
	}
	if len(payments) == 0 {
		return invalid("la venta debe tener al menos un pago")
	}
	if len(payments) > MaxPayments {
		return invalid("la venta excede el máximo de %d pagos", MaxPayments)
	}
	for i, p := range payments {
		if !validMethods[p.Method] {
			return invalid("método de pago inválido en el pago %d", i+1)
		}
		if !finite(p.Amount) || p.Amount <= 0 || p.Amount > MaxPaymentAmt {
			return invalid("monto inválido en el pago %d: debe ser mayor que 0", i+1)
		}
	}
	return nil
}

// Compute recalcula la venta con los precios del catálogo y aplica el tope de
// descuento del tenant. Debe llamarse dentro de db.WithTenant.
func Compute(ctx context.Context, tx pgx.Tx, tenantID string, items []ItemInput) (*Result, error) {
	var maxDiscount float64
	if err := tx.QueryRow(ctx,
		"SELECT max_discount_pct FROM tenants WHERE id = $1", tenantID,
	).Scan(&maxDiscount); err != nil {
		return nil, fmt.Errorf("leer tope de descuento: %w", err)
	}

	res := &Result{Lines: make([]Line, 0, len(items))}
	for _, it := range items {
		if it.DiscountPct > maxDiscount {
			return nil, invalid("descuento %.2f%% supera el máximo permitido %.2f%%", it.DiscountPct, maxDiscount)
		}
		li := Line{ItemID: it.ItemID, Quantity: it.Quantity, DiscountPct: it.DiscountPct}
		if err := tx.QueryRow(ctx, `
			SELECT name, base_price, tax_rate_pct
			FROM items
			WHERE id = $1 AND tenant_id = $2 AND is_active = true AND deleted_at IS NULL
		`, it.ItemID, tenantID).Scan(&li.ItemName, &li.UnitPrice, &li.TaxRatePct); err != nil {
			if errors.Is(err, pgx.ErrNoRows) {
				return nil, &ItemNotFoundError{ItemID: it.ItemID}
			}
			return nil, fmt.Errorf("leer ítem: %w", err)
		}
		lineBeforeTax := li.UnitPrice * (1 - li.DiscountPct/100) * li.Quantity
		lineTax := lineBeforeTax * (li.TaxRatePct / 100)
		li.LineTotal = lineBeforeTax + lineTax
		res.Subtotal += lineBeforeTax
		res.TaxTotal += lineTax
		res.Lines = append(res.Lines, li)
	}
	res.Total = res.Subtotal + res.TaxTotal
	return res, nil
}

// CheckPayments exige que la suma de los pagos cubra el total de la venta.
func CheckPayments(total float64, payments []PaymentInput) error {
	var sum float64
	for _, p := range payments {
		sum += p.Amount
	}
	if sum < total-paymentTolerance {
		return invalid("el total de pagos (%.2f) no cubre el total de la venta (%.2f)", sum, total)
	}
	return nil
}

// VerifyShift comprueba que el turno exista, sea del tenant y del cajero.
// Si requireOpen es true, además debe seguir abierto (venta online).
func VerifyShift(ctx context.Context, tx pgx.Tx, tenantID, shiftID, cashierID string, requireOpen bool) error {
	if shiftID == "" {
		return invalid("shift_id requerido")
	}
	var ok bool
	if err := tx.QueryRow(ctx, `
		SELECT EXISTS(
		    SELECT 1 FROM cash_shifts
		    WHERE id::text = $1 AND tenant_id = $2 AND cashier_id = $3
		      AND ($4 = false OR status = 'open')
		)
	`, shiftID, tenantID, cashierID, requireOpen).Scan(&ok); err != nil {
		return fmt.Errorf("verificar turno: %w", err)
	}
	if !ok {
		return invalid("turno de caja inválido o no pertenece al cajero")
	}
	return nil
}

// VerifyDevice comprueba que el dispositivo esté enrolado y activo en el tenant.
func VerifyDevice(ctx context.Context, tx pgx.Tx, tenantID, deviceID string) error {
	if deviceID == "" {
		return invalid("la sesión no está ligada a un dispositivo enrolado")
	}
	var ok bool
	if err := tx.QueryRow(ctx, `
		SELECT EXISTS(
		    SELECT 1 FROM devices
		    WHERE id::text = $1 AND tenant_id = $2 AND status = 'active'
		)
	`, deviceID, tenantID).Scan(&ok); err != nil {
		return fmt.Errorf("verificar dispositivo: %w", err)
	}
	if !ok {
		return invalid("dispositivo no enrolado o revocado")
	}
	return nil
}
