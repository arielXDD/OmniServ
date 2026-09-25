// Comando provision: aprovisionamiento seguro para cualquier entorno (también producción).
//
//   - Fija la contraseña del rol de la API (DB_APP_USER) desde DB_APP_PASSWORD.
//   - Crea el superadmin desde SUPERADMIN_EMAIL / SUPERADMIN_PASSWORD si no existe.
//     Con -reset-superadmin actualiza su contraseña.
//
// Se ejecuta con el usuario de migraciones (DB_USER), después de `make migrate`:
//
//	go run ./cmd/provision
//
// Nunca imprime contraseñas. Reemplaza las contraseñas fijas que vivían en las
// migraciones 007 y 011 y en el seed (hallazgo H6, tarea F2.1).
package main

import (
	"context"
	"flag"
	"fmt"
	"os"

	"github.com/joho/godotenv"

	"github.com/ariel/omniserv-api/internal/platform/bootstrap"
	"github.com/ariel/omniserv-api/internal/platform/config"
	"github.com/ariel/omniserv-api/internal/platform/db"
	"github.com/ariel/omniserv-api/internal/platform/logger"
)

func fail(format string, args ...interface{}) {
	fmt.Fprintf(os.Stderr, "❌ "+format+"\n", args...)
	os.Exit(1)
}

func main() {
	resetSuperadmin := flag.Bool("reset-superadmin", false, "actualizar la contraseña del superadmin si ya existe")
	flag.Parse()

	for _, f := range []string{".env", "../.env", "../../.env"} {
		if godotenv.Load(f) == nil {
			break
		}
	}
	cfg, err := config.Load()
	if err != nil {
		fail("configuración: %v", err)
	}
	log, _ := logger.New(cfg.Log.Level, cfg.Log.Format)
	ctx := context.Background()

	adminCfg := cfg.Database
	adminCfg.DSN = adminCfg.AdminDSN
	admin, err := db.New(ctx, &adminCfg, log)
	if err != nil {
		fail("conectar con el usuario de migraciones: %v", err)
	}
	defer admin.Close()

	minLen := 16
	if cfg.App.IsDevelopment() {
		minLen = 12
	}

	// 1. Rol de la API
	if cfg.Database.AppUserFallback {
		if !cfg.App.IsDevelopment() {
			fail("DB_APP_USER y DB_APP_PASSWORD son obligatorios")
		}
		fmt.Println("⚠️  DB_APP_USER no configurado: se omite la contraseña del rol de la API (solo desarrollo)")
	} else {
		if err := bootstrap.ValidatePassword(cfg.Database.Password, minLen); err != nil {
			fail("DB_APP_PASSWORD: %v", err)
		}
		if err := bootstrap.SetRolePassword(ctx, admin, cfg.Database.User, cfg.Database.Password); err != nil {
			fail("fijar contraseña de %s: %v", cfg.Database.User, err)
		}
		fmt.Printf("✅ Contraseña del rol %s actualizada desde DB_APP_PASSWORD\n", cfg.Database.User)
	}

	// 2. Superadmin
	if cfg.SuperAdmin.Email == "" {
		fmt.Println("ℹ️  SUPERADMIN_EMAIL vacío: no se crea superadmin")
		return
	}
	if err := bootstrap.ValidatePassword(cfg.SuperAdmin.Password, minLen); err != nil {
		fail("SUPERADMIN_PASSWORD: %v", err)
	}
	changed, err := bootstrap.EnsureSuperAdmin(ctx, admin, cfg.SuperAdmin.Email, cfg.SuperAdmin.Password, "OmniServ SuperAdmin", *resetSuperadmin)
	if err != nil {
		fail("superadmin: %v", err)
	}
	switch {
	case changed && *resetSuperadmin:
		fmt.Println("✅ Superadmin creado o contraseña actualizada")
	case changed:
		fmt.Println("✅ Superadmin creado")
	default:
		fmt.Println("ℹ️  El superadmin ya existía; su contraseña no se modificó (use -reset-superadmin)")
	}
	if !cfg.App.IsDevelopment() {
		fmt.Println("ℹ️  En producción el superadmin debe dar de alta su MFA en el primer inicio de sesión")
	}
}
