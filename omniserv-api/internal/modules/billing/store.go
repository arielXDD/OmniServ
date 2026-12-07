package billing

import (
	"context"
	"errors"
	"sync"

	"github.com/google/uuid"
)

var (
	errOrderNotFound  = errors.New("pedido no encontrado")
	errAmountMismatch = errors.New("el monto pagado no coincide")
	errOrderRejected  = errors.New("el pedido fue rechazado")
)

// Order es un pedido de contratación antes o después del pago.
type Order struct {
	ID           string
	Email        string
	OwnerName    string
	BusinessName string
	Slug         string
	Billing      string
	ScaleTier    string
	Users        int
	Branches     int
	ServiceIDs   []string
	VerticalID   string
	AmountCents  int
	ClaimHash    string
	PreferenceID string
	Status       string
	TenantID     string
	Secret       []byte
	Revealed     bool
}

// RevealResult es lo que puede ver quien conserva el claim del navegador.
type RevealResult struct {
	Status       string
	BusinessName string
	Email        string
	AmountCents  int
	Secret       []byte
	Fresh        bool
}

// ProvisionInput son los datos que solo existen al confirmar el pago.
type ProvisionInput struct {
	OrderID      string
	PaymentID    string
	AmountCents  int
	PasswordHash string
	CodeHash     string
	CodeHint     string
	Template     string
	Modules      []string
	WebModules   []string // solo para tenants.modules (ver Quote.WebModules)
	Plan         string
	Secret       []byte
}

// Store persiste pedidos. La implementación SQL usa funciones SECURITY DEFINER.
type Store interface {
	Create(ctx context.Context, o Order) (string, error)
	AttachPreference(ctx context.Context, id, preferenceID string) error
	Load(ctx context.Context, id string) (Order, error)
	Provision(ctx context.Context, in ProvisionInput) (tenantID string, created bool, err error)
	Reveal(ctx context.Context, id, claimHash string) (RevealResult, error)
}

// MemStore guarda pedidos en memoria para las pruebas del flujo.
type MemStore struct {
	mu     sync.Mutex
	orders map[string]Order
}

func NewMemStore() *MemStore {
	return &MemStore{orders: map[string]Order{}}
}

func (m *MemStore) Create(_ context.Context, o Order) (string, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	if o.ID == "" {
		o.ID = uuid.NewString()
	}
	o.Status = "pending"
	m.orders[o.ID] = o
	return o.ID, nil
}

func (m *MemStore) Load(_ context.Context, id string) (Order, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	o, ok := m.orders[id]
	if !ok {
		return Order{}, errOrderNotFound
	}
	o.Secret = nil
	return o, nil
}

func (m *MemStore) AttachPreference(_ context.Context, id, preferenceID string) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	o, ok := m.orders[id]
	if !ok {
		return errOrderNotFound
	}
	o.PreferenceID = preferenceID
	m.orders[id] = o
	return nil
}

func (m *MemStore) Provision(_ context.Context, in ProvisionInput) (string, bool, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	o, ok := m.orders[in.OrderID]
	if !ok {
		return "", false, errOrderNotFound
	}
	if o.Status == "provisioned" {
		return o.TenantID, false, nil
	}
	if o.Status == "rejected" {
		return "", false, errOrderRejected
	}
	if o.AmountCents != in.AmountCents {
		o.Status = "rejected"
		m.orders[in.OrderID] = o
		return "", false, errAmountMismatch
	}
	o.Status = "provisioned"
	o.TenantID = "tenant-" + in.OrderID
	o.Secret = append([]byte(nil), in.Secret...)
	m.orders[in.OrderID] = o
	return o.TenantID, true, nil
}

func (m *MemStore) Reveal(_ context.Context, id, claim string) (RevealResult, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	o, ok := m.orders[id]
	if !ok || o.ClaimHash != claim {
		return RevealResult{}, errOrderNotFound
	}
	res := RevealResult{Status: o.Status, BusinessName: o.BusinessName, Email: o.Email, AmountCents: o.AmountCents}
	if o.Status == "provisioned" && !o.Revealed && len(o.Secret) > 0 {
		res.Secret = append([]byte(nil), o.Secret...)
		res.Fresh = true
		o.Revealed = true
		o.Secret = nil
		m.orders[id] = o
	}
	return res, nil
}
