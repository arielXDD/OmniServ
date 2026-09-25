package db

import (
	"context"
	"errors"
	"fmt"
	"time"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
	"go.uber.org/zap"

	"github.com/ariel/omniserv-api/internal/platform/config"
)

// ErrNoTenant se devuelve si se intenta abrir una transacción de negocio sin tenant.
var ErrNoTenant = errors.New("db: tenant_id vacío en WithTenant")

// RoleInfo describe los privilegios del rol con el que está conectada la API.
type RoleInfo struct {
	Name      string
	Superuser bool
	BypassRLS bool
}

// CurrentRole consulta el rol de la conexión. La API debe correr con un rol sin
// SUPERUSER ni BYPASSRLS; si no, la RLS no protege nada (hallazgo C1).
func (p *Pool) CurrentRole(ctx context.Context) (RoleInfo, error) {
	var ri RoleInfo
	err := p.QueryRow(ctx, `
		SELECT rolname, rolsuper, rolbypassrls FROM pg_roles WHERE rolname = current_user
	`).Scan(&ri.Name, &ri.Superuser, &ri.BypassRLS)
	return ri, err
}

// Pool encapsula el pool de conexiones PostgreSQL.
type Pool struct {
	*pgxpool.Pool
	log *zap.Logger
}

// New crea y verifica el pool de conexiones con pgxpool.
// Configura el BeforeAcquire hook para establecer app.tenant_id en cada conexión.
func New(ctx context.Context, cfg *config.DatabaseConfig, log *zap.Logger) (*Pool, error) {
	poolCfg, err := pgxpool.ParseConfig(cfg.DSN)
	if err != nil {
		return nil, fmt.Errorf("parsear DSN de postgres: %w", err)
	}

	poolCfg.MaxConns = cfg.MaxConns
	poolCfg.MinConns = cfg.MinConns
	poolCfg.MaxConnLifetime = 30 * time.Minute
	poolCfg.MaxConnIdleTime = 5 * time.Minute
	poolCfg.HealthCheckPeriod = 1 * time.Minute

	// Tipos personalizados: registro de UUID para pgx
	poolCfg.AfterConnect = func(ctx context.Context, conn *pgx.Conn) error {
		// Cargar el type map para UUID automáticamente
		return nil
	}

	pool, err := pgxpool.NewWithConfig(ctx, poolCfg)
	if err != nil {
		return nil, fmt.Errorf("crear pool de postgres: %w", err)
	}

	// Verificar conectividad
	if err := pool.Ping(ctx); err != nil {
		return nil, fmt.Errorf("ping a postgres: %w", err)
	}

	log.Info("conectado a PostgreSQL",
		zap.String("host", cfg.Host),
		zap.String("db", cfg.Name),
		zap.Int32("max_conns", cfg.MaxConns),
	)

	return &Pool{Pool: pool, log: log}, nil
}

// WithTenant ejecuta fn dentro de una transacción con el tenant_id establecido en el contexto.
// Esta es la única manera correcta de ejecutar queries de negocio:
//
//	db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error { ... })
func (p *Pool) WithTenant(ctx context.Context, tenantID string, fn func(pgx.Tx) error) error {
	// Sin tenant la RLS no dejaría ver nada; es un error de programación, no un caso válido.
	if tenantID == "" {
		return ErrNoTenant
	}
	conn, err := p.Acquire(ctx)
	if err != nil {
		return fmt.Errorf("adquirir conexión: %w", err)
	}
	defer conn.Release()

	tx, err := conn.Begin(ctx)
	if err != nil {
		return fmt.Errorf("iniciar transacción: %w", err)
	}
	defer func() {
		// Rollback silencioso si fn ya hizo commit
		_ = tx.Rollback(ctx)
	}()

	// Establecer el tenant en el contexto de sesión PostgreSQL
	// La RLS usará current_tenant_id() que lee esta variable
	if _, err := tx.Exec(ctx,
		"SELECT set_config('app.tenant_id', $1, true)", tenantID,
	); err != nil {
		return fmt.Errorf("establecer app.tenant_id: %w", err)
	}

	if err := fn(tx); err != nil {
		return err
	}

	return tx.Commit(ctx)
}

// WithNoTenant ejecuta fn en una transacción SIN tenant (app.tenant_id vacío → NULL).
// Con el rol omniserv_app la RLS solo deja ver/escribir filas con tenant_id NULL
// (p. ej. auditoría de plataforma) y llamar a las funciones SECURITY DEFINER de la
// migración 014 (login, refresh, superadmin). NO da acceso a datos de ningún negocio.
// Con el superusuario (seed, migraciones) la RLS no aplica.
func (p *Pool) WithNoTenant(ctx context.Context, fn func(pgx.Tx) error) error {
	conn, err := p.Acquire(ctx)
	if err != nil {
		return fmt.Errorf("adquirir conexión: %w", err)
	}
	defer conn.Release()

	tx, err := conn.Begin(ctx)
	if err != nil {
		return fmt.Errorf("iniciar transacción: %w", err)
	}
	defer func() {
		_ = tx.Rollback(ctx)
	}()

	// app.tenant_id vacío: current_tenant_id() devuelve NULL
	if _, err := tx.Exec(ctx, "SET LOCAL app.tenant_id = ''"); err != nil {
		return fmt.Errorf("limpiar app.tenant_id: %w", err)
	}

	if err := fn(tx); err != nil {
		return err
	}

	return tx.Commit(ctx)
}

// Close cierra el pool de conexiones.
func (p *Pool) Close() {
	p.Pool.Close()
	p.log.Info("pool de PostgreSQL cerrado")
}
