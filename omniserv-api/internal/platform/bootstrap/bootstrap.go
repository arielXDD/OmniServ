// Package bootstrap aprovisiona lo que no debe vivir en las migraciones ni en el
// código: la contraseña del rol de base de datos de la API y la cuenta de
// superadmin (hallazgo H6, tarea F2.1). Lo usan cmd/provision y cmd/seed.
package bootstrap

import (
	"context"
	"crypto/rand"
	"encoding/base64"
	"errors"
	"fmt"
	"strings"

	"github.com/jackc/pgx/v5"
	"golang.org/x/crypto/bcrypt"

	"github.com/ariel/omniserv-api/internal/platform/db"
)

// Contraseñas que alguna vez estuvieron escritas en el repositorio: nunca se aceptan.
var knownDefaults = map[string]bool{
	"superadmin2026!":         true,
	"omniserv2026!":           true,
	"cajero123!":              true,
	"change_in_production":    true,
	"omniserv_app_secure_pw":  true,
	"omniserv_dev_password":   true,
	"cambiar_esta_contrasena": true,
	"change_me_in_production": true,
}

// ValidatePassword exige al menos `min` caracteres, que no sea una contraseña
// publicada en el repositorio y un mínimo de variedad (6 caracteres distintos).
// Siguiendo NIST SP 800-63B se prioriza la longitud sobre reglas de composición.
func ValidatePassword(pw string, min int) error {
	if len(pw) < min {
		return fmt.Errorf("debe tener al menos %d caracteres", min)
	}
	if knownDefaults[strings.ToLower(pw)] {
		return errors.New("es una contraseña por defecto publicada en el repositorio")
	}
	distinct := map[rune]bool{}
	for _, r := range pw {
		distinct[r] = true
	}
	if len(distinct) < 6 {
		return errors.New("es demasiado repetitiva")
	}
	return nil
}

// RandomPassword genera una contraseña aleatoria segura (24 bytes → 32 caracteres).
func RandomPassword() string {
	b := make([]byte, 24)
	if _, err := rand.Read(b); err != nil {
		panic("crypto/rand no disponible: " + err.Error())
	}
	return base64.RawURLEncoding.EncodeToString(b)
}

// SetRolePassword fija la contraseña de un rol de base de datos sin concatenar SQL:
// format('%L') la escapa dentro de PostgreSQL. Requiere el usuario de migraciones.
func SetRolePassword(ctx context.Context, admin *db.Pool, role, password string) error {
	return admin.WithNoTenant(ctx, func(tx pgx.Tx) error {
		var exists bool
		if err := tx.QueryRow(ctx, `SELECT EXISTS(SELECT 1 FROM pg_roles WHERE rolname = $1)`, role).Scan(&exists); err != nil {
			return err
		}
		if !exists {
			return fmt.Errorf("el rol %s no existe: aplique las migraciones primero", role)
		}
		var stmt string
		if err := tx.QueryRow(ctx, `SELECT format('ALTER ROLE %I WITH LOGIN PASSWORD %L', $1::text, $2::text)`, role, password).Scan(&stmt); err != nil {
			return err
		}
		_, err := tx.Exec(ctx, stmt)
		return err
	})
}

// EnsureSuperAdmin crea el superadmin si no existe. Si ya existe no toca su
// contraseña (para cambiarla se usa reset=true de forma explícita).
// Devuelve true si lo creó o actualizó.
func EnsureSuperAdmin(ctx context.Context, admin *db.Pool, email, password, fullName string, reset bool) (bool, error) {
	email = strings.ToLower(strings.TrimSpace(email))
	if email == "" {
		return false, errors.New("SUPERADMIN_EMAIL vacío")
	}
	hash, err := bcrypt.GenerateFromPassword([]byte(password), 12)
	if err != nil {
		return false, err
	}
	var changed bool
	err = admin.WithNoTenant(ctx, func(tx pgx.Tx) error {
		q := `INSERT INTO superadmins (email, password_hash, full_name) VALUES ($1, $2, $3)
		      ON CONFLICT (email) DO NOTHING`
		if reset {
			q = `INSERT INTO superadmins (email, password_hash, full_name) VALUES ($1, $2, $3)
			     ON CONFLICT (email) DO UPDATE SET password_hash = EXCLUDED.password_hash`
		}
		tag, err := tx.Exec(ctx, q, email, string(hash), fullName)
		changed = err == nil && tag.RowsAffected() > 0
		return err
	})
	return changed, err
}
