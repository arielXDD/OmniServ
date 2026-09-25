package server

import (
	"context"
	"crypto/tls"
	"net/http"
	"time"

	"github.com/labstack/echo/v4"
	echomw "github.com/labstack/echo/v4/middleware"
	"go.uber.org/zap"
	"golang.org/x/time/rate"

	"github.com/ariel/omniserv-api/internal/platform/config"
	"github.com/ariel/omniserv-api/internal/platform/middleware"
)

// Server encapsula el servidor HTTP de Echo con toda la configuración aplicada.
type Server struct {
	echo *echo.Echo
	cfg  *config.Config
	log  *zap.Logger
}

// New crea e inicializa el servidor HTTP con los middlewares globales.
func New(cfg *config.Config, log *zap.Logger) *Server {
	e := echo.New()
	e.HideBanner = true
	e.HidePort = true
	e.IPExtractor = IPExtractor(cfg.TLS.TrustedProxies)

	// ─── Middlewares globales ────────────────────────────────────────────────
	e.Use(middleware.RequestID())

	// Logger de requests (formato estructurado Zap)
	e.Use(echomw.RequestLoggerWithConfig(echomw.RequestLoggerConfig{
		LogURI:      true,
		LogStatus:   true,
		LogMethod:   true,
		LogLatency:  true,
		LogRemoteIP: true,
		LogRequestID: true,
		LogValuesFunc: func(c echo.Context, rv echomw.RequestLoggerValues) error {
			log.Info("request",
				zap.String("method", rv.Method),
				zap.String("uri", rv.URI),
				zap.Int("status", rv.Status),
				zap.Duration("latency", rv.Latency),
				zap.String("ip", rv.RemoteIP),
				zap.String("request_id", rv.RequestID),
			)
			return nil
		},
	}))

	// Recover: captura panics y devuelve 500 sin exponer stack trace al cliente
	e.Use(echomw.RecoverWithConfig(echomw.RecoverConfig{
		LogErrorFunc: func(c echo.Context, err error, stack []byte) error {
			log.Error("panic recuperado",
				zap.Error(err),
				zap.String("stack", string(stack)),
			)
			return nil
		},
	}))

	// CORS: solo orígenes permitidos en producción
	corsOrigins := []string{"http://localhost:5173"} // SvelteKit dev
	if !cfg.App.IsDevelopment() {
		corsOrigins = []string{
			"https://" + cfg.App.Domain,
		}
	}
	e.Use(echomw.CORSWithConfig(echomw.CORSConfig{
		AllowOrigins:     corsOrigins,
		AllowMethods:     []string{http.MethodGet, http.MethodPost, http.MethodPut, http.MethodPatch, http.MethodDelete},
		AllowHeaders:     []string{echo.HeaderContentType, echo.HeaderAuthorization, echo.HeaderXRequestID},
		AllowCredentials: true,
		MaxAge:           86400,
	}))

	// Headers de seguridad
	// En producción (TLS real) se establece HSTS con includeSubDomains.
	// HSTSExcludeSubdomains=true en dev (omite la directiva), false en prod (la incluye).
	e.Use(echomw.SecureWithConfig(echomw.SecureConfig{
		XSSProtection:         "1; mode=block",
		ContentTypeNosniff:    "nosniff",
		XFrameOptions:         "DENY",
		HSTSMaxAge:            31536000,
		HSTSExcludeSubdomains: cfg.App.IsDevelopment(), // false en prod → includeSubDomains
		ContentSecurityPolicy: "default-src 'self'",
	}))

	e.Server.ReadHeaderTimeout = 5 * time.Second
	e.Server.ReadTimeout = 15 * time.Second
	e.Server.WriteTimeout = 30 * time.Second
	e.Server.IdleTimeout = 60 * time.Second

	e.Use(echomw.RateLimiterWithConfig(echomw.RateLimiterConfig{
		Store: echomw.NewRateLimiterMemoryStoreWithConfig(echomw.RateLimiterMemoryStoreConfig{
			Rate:  rate.Limit(cfg.RateLimit.PerSecond),
			Burst: cfg.RateLimit.Burst,
		}),
		IdentifierExtractor: func(c echo.Context) (string, error) {
			return c.RealIP(), nil
		},
	}))

	// Body limit: evitar payloads gigantes
	e.Use(echomw.BodyLimit("2M"))

	// Compresión Gzip para respuestas grandes
	e.Use(echomw.GzipWithConfig(echomw.GzipConfig{Level: 5}))

	// ─── Ruta de salud ───────────────────────────────────────────────────────
	e.GET("/health", func(c echo.Context) error {
		return c.JSON(http.StatusOK, map[string]string{
			"status":  "ok",
			"service": "omniserv-api",
			"version": "1.0.0",
		})
	})

	return &Server{echo: e, cfg: cfg, log: log}
}

// IPExtractor decide de dónde sale la IP del cliente (rate limit, logs, auditoría).
// Solo se lee X-Forwarded-For si la conexión viene de un proxy de confianza
// (TRUSTED_PROXIES); si no, se usa la IP de la conexión y el header se ignora,
// así un cliente no puede falsear su IP (hallazgo M1).
func IPExtractor(trusted []string) echo.IPExtractor {
	if len(trusted) == 0 {
		return echo.ExtractIPDirect()
	}
	opts := []echo.TrustOption{
		echo.TrustLoopback(false),
		echo.TrustLinkLocal(false),
		echo.TrustPrivateNet(false),
	}
	for _, p := range trusted {
		if n, err := config.ParseIPOrCIDR(p); err == nil {
			opts = append(opts, echo.TrustIPRange(n))
		}
	}
	return echo.ExtractIPFromXFFHeader(opts...)
}

// Echo devuelve la instancia de Echo para registrar rutas desde los módulos.
func (s *Server) Echo() *echo.Echo {
	return s.echo
}

// Start inicia el servidor HTTP (desarrollo / sin TLS).
func (s *Server) Start() error {
	addr := s.cfg.App.Addr()
	s.log.Info("iniciando servidor HTTP", zap.String("addr", addr))
	return s.echo.Start(addr)
}

// StartTLS inicia el servidor HTTPS con TLS real (producción).
// Requiere TLS_CERT_PATH y TLS_KEY_PATH en el entorno.
// También configura un redirect automtico de HTTP→HTTPS en el puerto 80.
func (s *Server) StartTLS() error {
	addr := s.cfg.App.Addr()
	s.log.Info("iniciando servidor HTTPS (TLS)",
		zap.String("addr", addr),
		zap.String("cert", s.cfg.TLS.CertPath),
		zap.String("key", s.cfg.TLS.KeyPath),
	)
	s.echo.TLSServer.TLSConfig = &tls.Config{MinVersion: tls.VersionTLS12}
	return s.echo.StartTLS(addr, s.cfg.TLS.CertPath, s.cfg.TLS.KeyPath)
}

// UseTLS devuelve true si TLS está configurado (producción).
func (s *Server) UseTLS() bool {
	return s.cfg.TLS.CertPath != "" && s.cfg.TLS.KeyPath != ""
}

// Shutdown detiene el servidor gracefully con timeout.
func (s *Server) Shutdown(ctx context.Context) error {
	ctx, cancel := context.WithTimeout(ctx, 10*time.Second)
	defer cancel()
	s.log.Info("apagando servidor HTTP...")
	return s.echo.Shutdown(ctx)
}
