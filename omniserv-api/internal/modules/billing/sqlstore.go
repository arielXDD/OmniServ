package billing

import (
	"context"
	"errors"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgconn"

	"github.com/ariel/omniserv-api/internal/platform/db"
)

// SQLStore llama a las funciones de la migración 020.
type SQLStore struct {
	db *db.Pool
}

func NewSQLStore(pool *db.Pool) *SQLStore {
	return &SQLStore{db: pool}
}

func (s *SQLStore) Create(ctx context.Context, o Order) (string, error) {
	var id string
	err := s.db.WithNoTenant(ctx, func(tx pgx.Tx) error {
		return tx.QueryRow(ctx, `
			SELECT billing_create_order($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12)::text
		`, o.Email, o.OwnerName, o.BusinessName, o.Slug, o.Billing, o.ScaleTier,
			o.Users, o.Branches, o.ServiceIDs, o.VerticalID, o.AmountCents, o.ClaimHash,
		).Scan(&id)
	})
	return id, err
}

func (s *SQLStore) AttachPreference(ctx context.Context, id, preferenceID string) error {
	return s.db.WithNoTenant(ctx, func(tx pgx.Tx) error {
		_, err := tx.Exec(ctx, `SELECT billing_attach_preference($1, $2)`, id, preferenceID)
		return err
	})
}

func (s *SQLStore) Load(ctx context.Context, id string) (Order, error) {
	var o Order
	var vertical *string
	err := s.db.WithNoTenant(ctx, func(tx pgx.Tx) error {
		err := tx.QueryRow(ctx, `
			SELECT email, owner_name, business_name, billing_period, scale_tier,
			       users_count, branches_count, service_ids, vertical_id, amount_cents, status, claim_hash
			FROM billing_load_order($1)
		`, id).Scan(&o.Email, &o.OwnerName, &o.BusinessName, &o.Billing, &o.ScaleTier,
			&o.Users, &o.Branches, &o.ServiceIDs, &vertical, &o.AmountCents, &o.Status, &o.ClaimHash)
		if errors.Is(err, pgx.ErrNoRows) {
			return errOrderNotFound
		}
		return err
	})
	if vertical != nil {
		o.VerticalID = *vertical
	}
	o.ID = id
	return o, err
}

// OwnerPasswordHash: la contraseña elegida para el dueño del negocio ("" si no hay).
func (s *SQLStore) OwnerPasswordHash(ctx context.Context, orderID string) (string, error) {
	var h *string
	err := s.db.WithNoTenant(ctx, func(tx pgx.Tx) error {
		return tx.QueryRow(ctx, `SELECT billing_owner_password($1::uuid)`, orderID).Scan(&h)
	})
	if err != nil || h == nil {
		return "", err
	}
	return *h, nil
}

func (s *SQLStore) Provision(ctx context.Context, in ProvisionInput) (string, bool, error) {
	var tenantID string
	var created bool
	err := s.db.WithNoTenant(ctx, func(tx pgx.Tx) error {
		err := tx.QueryRow(ctx, `
			SELECT tenant_id::text, created FROM billing_provision($1,$2,$3,$4,$5,$6,$7,$8,$9,$10)
		`, in.OrderID, in.PaymentID, in.AmountCents, in.PasswordHash, in.CodeHash, in.CodeHint,
			in.Template, in.Modules, in.Plan, in.Secret,
		).Scan(&tenantID, &created)
		return err
	})
	if err != nil {
		var pgErr *pgconn.PgError
		if errors.As(err, &pgErr) {
			switch pgErr.Code {
			case "P0002":
				return "", false, errOrderNotFound
			case "22023":
				if pgErr.Message == "amount_mismatch" {
					return "", false, errAmountMismatch
				}
				return "", false, errOrderRejected
			}
		}
		return "", false, err
	}
	// Las funciones web del plan (escaparate) se suman al negocio; el código de
	// activación conserva solo los módulos de la app móvil. Idempotente: un webhook
	// repetido no duplica nada.
	if len(in.WebModules) > 0 {
		err = s.db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error {
			_, err := tx.Exec(ctx, `
				UPDATE tenants SET modules = ARRAY(
					SELECT DISTINCT m FROM unnest(modules || $2::text[]) AS m ORDER BY m
				)
				WHERE id = $1 AND NOT (modules @> $2::text[])
			`, tenantID, in.WebModules)
			return err
		})
		if err != nil {
			return "", false, err
		}
	}
	return tenantID, created, nil
}

func (s *SQLStore) Reveal(ctx context.Context, id, claim string) (RevealResult, error) {
	var res RevealResult
	err := s.db.WithNoTenant(ctx, func(tx pgx.Tx) error {
		err := tx.QueryRow(ctx, `
			SELECT status, business_name, email, amount_cents, secret_blob, fresh
			FROM billing_reveal($1, $2)
		`, id, claim).Scan(&res.Status, &res.BusinessName, &res.Email, &res.AmountCents, &res.Secret, &res.Fresh)
		if errors.Is(err, pgx.ErrNoRows) {
			return errOrderNotFound
		}
		return err
	})
	return res, err
}
