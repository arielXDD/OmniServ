package main

import (
	"context"
	"os"
	"os/signal"
	"syscall"
	"time"

	"github.com/golang-jwt/jwt/v5"
	"github.com/joho/godotenv"
	"github.com/redis/go-redis/v9"
	"go.uber.org/zap"

	"github.com/ariel/omniserv-api/internal/modules/activation"
	"github.com/ariel/omniserv-api/internal/modules/appointments"
	"github.com/ariel/omniserv-api/internal/modules/auth"
	"github.com/ariel/omniserv-api/internal/modules/billing"
	"github.com/ariel/omniserv-api/internal/modules/catalog"
	"github.com/ariel/omniserv-api/internal/modules/crm"
	"github.com/ariel/omniserv-api/internal/modules/inventory"
	"github.com/ariel/omniserv-api/internal/modules/membership"
	"github.com/ariel/omniserv-api/internal/modules/pos"
	"github.com/ariel/omniserv-api/internal/modules/reports"
	"github.com/ariel/omniserv-api/internal/modules/push"
	"github.com/ariel/omniserv-api/internal/modules/sites"
	"github.com/ariel/omniserv-api/internal/modules/sync"
	"github.com/ariel/omniserv-api/internal/modules/tenant"
	"github.com/ariel/omniserv-api/internal/platform/config"
	"github.com/ariel/omniserv-api/internal/platform/db"
	"github.com/ariel/omniserv-api/internal/platform/logger"
	"github.com/ariel/omniserv-api/internal/platform/middleware"
	"github.com/ariel/omniserv-api/internal/platform/ratelimit"
	"github.com/ariel/omniserv-api/internal/platform/server"
	"github.com/ariel/omniserv-api/internal/platform/webpush"
)

func main() {
	// ─── 1. Cargar .env (solo en desarrollo; en producción usar variables del OS) ──
	for _, envFile := range []string{".env", "../.env", "../../.env"} {
		if err := godotenv.Load(envFile); err == nil {
			break
		}
	}

	// ─── 2. Configuración ─────────────────────────────────────────────────────────
	cfg, err := config.Load()
	if err != nil {
		panic("error cargando configuración: " + err.Error())
	}

	// ─── 3. Logger ────────────────────────────────────────────────────────────────
	log, err := logger.New(cfg.Log.Level, cfg.Log.Format)
	if err != nil {
		panic("error inicializando logger: " + err.Error())
	}
	defer log.Sync() //nolint:errcheck

	log.Info("iniciando OmniServ API",
		zap.String("env", cfg.App.Env),
		zap.String("version", "1.0.0"),
	)

	// ─── 4. Base de datos ─────────────────────────────────────────────────────────
	ctx := context.Background()
	pool, err := db.New(ctx, &cfg.Database, log)
	if err != nil {
		log.Fatal("no se pudo conectar a PostgreSQL", zap.Error(err))
	}
	defer pool.Close()

	// La RLS solo protege si la API NO es superusuario ni tiene BYPASSRLS (hallazgo C1).
	role, err := pool.CurrentRole(ctx)
	if err != nil {
		log.Fatal("no se pudo verificar el rol de base de datos", zap.Error(err))
	}
	if role.Superuser || role.BypassRLS {
		if !cfg.App.IsDevelopment() {
			log.Fatal("la API no puede conectarse con un rol superusuario o con BYPASSRLS: configure DB_APP_USER",
				zap.String("rol", role.Name))
		}
		log.Warn("INSEGURO: la API está conectada con un rol que se salta la RLS; configure DB_APP_USER=omniserv_app",
			zap.String("rol", role.Name))
	} else {
		log.Info("rol de base de datos sin privilegios de RLS", zap.String("rol", role.Name))
	}

	// ─── 4b. Redis: límites de intentos compartidos entre instancias ─────────────
	var limiter ratelimit.Limiter
	rdb := redis.NewClient(&redis.Options{
		Addr:     cfg.Redis.Addr,
		Password: cfg.Redis.Password,
		DB:       cfg.Redis.DB,
	})
	defer rdb.Close()
	if err := rdb.Ping(ctx).Err(); err != nil {
		if !cfg.App.IsDevelopment() {
			log.Fatal("Redis es obligatorio en producción para limitar intentos", zap.Error(err))
		}
		log.Warn("Redis no disponible: límites de intentos en memoria (solo desarrollo)", zap.Error(err))
		limiter = ratelimit.NewMemory()
	} else {
		limiter = ratelimit.NewRedis(rdb, log)
	}

	// ─── 5. Servidor HTTP ─────────────────────────────────────────────────────────
	srv := server.New(cfg, log)
	e := srv.Echo()

	// ─── 6. Cargar clave pública JWT para middlewares ─────────────────────────────
	pubKeyBytes, err := os.ReadFile(cfg.JWT.PublicKeyPath)
	if err != nil {
		log.Fatal("no se pudo leer la clave pública JWT", zap.Error(err))
	}

	// Middlewares reutilizables para las rutas protegidas
	authMW := middleware.AuthJWT(pubKeyBytes, cfg.JWT.Issuer, cfg.JWT.Audiences, cfg.JWT.SuperAdminAudience, log)
	tenantMW := middleware.TenantBind(log)

	// ─── 7. Registrar módulos ─────────────────────────────────────────────────────
	api := e.Group("/api/v1")

	// Módulo: Auth
	authSvc, err := auth.NewService(pool, &cfg.JWT, cfg.EncryptKey, log)
	if err != nil {
		log.Fatal("error inicializando módulo auth", zap.Error(err))
	}
	// D.35: entrar al POS con un código al correo (el mismo SMTP de "Mi cuenta"; sin SMTP,
	// en desarrollo el código vuelve en la respuesta y en producción la ruta responde 503).
	if m := billing.MailerFromEnv(); m != nil {
		authSvc.EnableLoginCodes(m, cfg.App.IsDevelopment())
	} else {
		authSvc.EnableLoginCodes(nil, cfg.App.IsDevelopment())
	}
	// D.37: el punto de venta se activa con el mismo código que la app de Android.
	if p := cfg.ActivationPepper; p != "" {
		authSvc.EnableTerminalActivation(p)
	} else {
		authSvc.EnableTerminalActivation("omniserv-pepper-de-desarrollo-no-usar-en-produccion")
	}
	authSvc.RegisterRoutes(api, limiter)

	// Módulo: POS
	posSvc := pos.NewService(pool, cfg, log)
	posSvc.RegisterRoutes(api, authMW, tenantMW)

	// Módulo: Sync
	syncSvc := sync.NewService(pool, &cfg.Sync, log)
	syncSvc.RegisterRoutes(api, authMW, tenantMW)

	// Módulo: Appointments
	apptSvc := appointments.NewService(pool, log)
	apptSvc.RegisterRoutes(api, authMW, tenantMW)

	// Módulo: Inventory
	invSvc := inventory.NewService(pool, log)
	invSvc.RegisterRoutes(api, authMW, tenantMW)

	// Módulo: Reports / Analytics
	reportsSvc := reports.NewService(pool, log)
	reportsSvc.RegisterRoutes(api, authMW, tenantMW)

	crmSvc := crm.NewService(pool, log)
	crmSvc.RegisterRoutes(api, authMW, tenantMW)

	catalogSvc := catalog.NewService(pool, log)
	catalogSvc.RegisterRoutes(api, authMW, tenantMW)

	tenantSvc := tenant.NewService(pool, log)
	tenantSvc.RegisterRoutes(api, authMW, tenantMW)

	// Notificaciones push de la PWA (PWA.7). Sin llaves VAPID el módulo queda apagado (503).
	var pushSender *webpush.Sender
	if pub, priv := os.Getenv("VAPID_PUBLIC_KEY"), os.Getenv("VAPID_PRIVATE_KEY"); pub != "" && priv != "" {
		pushSender, err = webpush.NewSender(pub, priv, getenvDefault("VAPID_SUBJECT", "mailto:soporte@omniserv.mx"))
		if err != nil {
			log.Fatal("llaves VAPID inválidas", zap.Error(err))
		}
	} else {
		log.Warn("VAPID_PUBLIC_KEY/VAPID_PRIVATE_KEY vacías: notificaciones push desactivadas (go run ./cmd/vapid)")
	}
	pushSvc := push.NewService(pool, pushSender, getenvDefault("PWA_PUBLIC_URL", os.Getenv("APP_PUBLIC_URL")), log)
	pushSvc.RegisterRoutes(api, authMW, tenantMW, limiter)

	// Sitio web del negocio (editor por bloques), sus imágenes y solicitudes de clientes.
	sites.NewService(pool, log).ConAvisos(pushSvc).RegisterRoutes(api, authMW, tenantMW, limiter)

	// Módulo: Activación de la app móvil por código de plantilla (M1)
	pepper := cfg.ActivationPepper
	if pepper == "" {
		// Solo desarrollo: config.Load exige ACTIVATION_PEPPER (≥32) en producción.
		log.Warn("ACTIVATION_PEPPER vacío: se usa un pepper de desarrollo")
		pepper = "omniserv-pepper-de-desarrollo-no-usar-en-produccion"
	}
	platformMW := middleware.AuthJWT(pubKeyBytes, cfg.JWT.Issuer, []string{cfg.JWT.SuperAdminAudience}, cfg.JWT.SuperAdminAudience, log)
	deviceMW := middleware.AuthJWT(pubKeyBytes, cfg.JWT.Issuer, []string{middleware.AudienceDevice}, cfg.JWT.SuperAdminAudience, log)
	privKeyBytes, err := os.ReadFile(cfg.JWT.PrivateKeyPath)
	if err != nil {
		log.Fatal("no se pudo leer la clave privada JWT", zap.Error(err))
	}
	privKey, err := jwt.ParseRSAPrivateKeyFromPEM(privKeyBytes)
	if err != nil {
		log.Fatal("clave privada JWT inválida", zap.Error(err))
	}
	activationSvc := activation.NewService(pool, pepper, activation.Signer{
		Key: privKey, Issuer: cfg.JWT.Issuer, AccessTTL: cfg.JWT.AccessExpiry,
	}, log)
	activationSvc.RegisterRoutes(api, authMW, tenantMW, platformMW, deviceMW, limiter)

	// Cobro de la contratación (Mercado Pago) y alta del negocio al confirmarse.
	mpToken := os.Getenv("MP_ACCESS_TOKEN")
	var gateway billing.Gateway
	if mpToken != "" {
		gateway = &billing.MPClient{Token: mpToken}
	}
	sealMaterial := cfg.EncryptKey
	if sealMaterial == "" {
		sealMaterial = "omniserv-billing-dev-key"
	}
	publicURL := os.Getenv("APP_PUBLIC_URL")
	if publicURL == "" {
		publicURL = "http://localhost:5173"
	}
	billingSvc := billing.New(billing.Options{
		Store:         billing.NewSQLStore(pool),
		Gateway:       gateway,
		WebhookSecret: os.Getenv("MP_WEBHOOK_SECRET"),
		PublicURL:     publicURL,
		Pepper:        pepper,
		SealKey:       billing.SealKey(sealMaterial),
		DevMode:       cfg.App.IsDevelopment() && gateway == nil,
		Log:           log,
		Mail:          billing.MailerFromEnv(),
		// D.38: para pagar hay que iniciar sesión en "Mi cuenta" (POST /cuenta/pagar).
		RequireAccount: true,
	})
	billingSvc.RegisterRoutes(api, limiter)
	// "Mi cuenta" de la web pública: entrar con código al correo (sin contraseña).
	account := billing.NewAccount(billing.AccountOptions{
		Pool: pool, Pepper: pepper, Mail: billing.MailerFromEnv(), PublicURL: publicURL,
		Development: cfg.App.IsDevelopment(), Log: log,
		DNSIP: os.Getenv("SITES_DNS_IP"), DNSTarget: os.Getenv("SITES_DNS_TARGET"),
	})
	account.EnableCheckout(billingSvc)
	account.RegisterRoutes(api, limiter)
	// Funciones de la app en la membresía del negocio y "Más funciones" (D.15).
	membership.NewService(pool, log, cfg.App.IsDevelopment() && gateway == nil).RegisterRoutes(api, authMW, tenantMW)
	// Panel de la plataforma (PA.1): planes de cada negocio, solo superadmin.
	billing.NewPlatform(pool, log).RegisterRoutes(api, platformMW)
	if gateway == nil && !cfg.App.IsDevelopment() {
		log.Warn("MP_ACCESS_TOKEN vacío: el checkout público responderá que los pagos no están configurados")
	}
	// Sync de los teléfonos activados (M2.2, M2.3): misma sesión y verificación que /device/*.
	syncSvc.RegisterDeviceRoutes(api, deviceMW, tenantMW, activationSvc.RequireActiveDevice)

	log.Info("módulos registrados: auth, pos, sync, appointments, inventory, reports, crm, catalog, tenant, membership, activation, billing")

	// ─── 8. Arranque graceful ─────────────────────────────────────────────────────
	// El servidor arranca en goroutine para que el signal handler funcione.
	go func() {
		start := srv.Start
		if srv.UseTLS() {
			// TLS directo en la API (sin proxy delante).
			start = srv.StartTLS
		} else if !cfg.App.IsDevelopment() {
			// Producción sin certificados: la validación de config exige TRUSTED_PROXIES,
			// es decir, la API solo escucha en la red interna detrás de Caddy (TLS).
			log.Info("TLS terminado por el proxy de confianza", zap.Strings("trusted_proxies", cfg.TLS.TrustedProxies))
		}
		if err := start(); err != nil {
			// ErrServerClosed es el error normal al hacer Shutdown; no es fatal.
			log.Info("servidor HTTP detenido", zap.Error(err))
		}
	}()

	// Esperar señal de apagado (Ctrl+C, SIGTERM de Docker/k8s)
	quit := make(chan os.Signal, 1)
	signal.Notify(quit, syscall.SIGINT, syscall.SIGTERM)
	sig := <-quit

	log.Info("señal de apagado recibida", zap.String("signal", sig.String()))

	shutdownCtx, cancel := context.WithTimeout(ctx, 15*time.Second)
	defer cancel()

	if err := srv.Shutdown(shutdownCtx); err != nil {
		log.Error("error en shutdown del servidor", zap.Error(err))
	}

	log.Info("OmniServ API apagado correctamente")
}

// getenvDefault devuelve la variable de entorno o el valor por defecto si está vacía.
func getenvDefault(key, def string) string {
	if v := os.Getenv(key); v != "" {
		return v
	}
	return def
}
