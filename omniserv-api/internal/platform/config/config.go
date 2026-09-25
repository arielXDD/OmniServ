package config

import (
	"fmt"
	"net/url"
	"os"
	"strconv"
	"strings"
	"time"
)

// Config contiene toda la configuración de la aplicación cargada desde variables de entorno.
type Config struct {
	App        AppConfig
	Database   DatabaseConfig
	Redis      RedisConfig
	JWT        JWTConfig
	RateLimit  RateLimitConfig
	Log        LogConfig
	Sync       SyncConfig
	SuperAdmin SuperAdminBootstrap
	TLS        TLSConfig
	EncryptKey string // APP_ENCRYPT_KEY: clave AES-256 para PII (pgcrypto)
}

type AppConfig struct {
	Env    string
	Port   string
	Host   string
	Domain string
}

type DatabaseConfig struct {
	User     string
	Password string
	Host     string
	Port     string
	Name     string
	MaxConns int32
	MinConns int32
	// DSN de la API: rol de aplicación sin privilegios (DB_APP_USER / DB_APP_PASSWORD).
	DSN string
	// AdminDSN: usuario de migraciones y seed (DB_USER / DB_PASSWORD). La API no lo usa.
	AdminDSN string
	// AppUserFallback es true si no se configuró DB_APP_USER y la API usa DB_USER
	// (solo se permite en desarrollo).
	AppUserFallback bool
}

type RedisConfig struct {
	Host     string
	Port     string
	Password string
	DB       int
	Addr     string
}

type JWTConfig struct {
	PrivateKeyPath    string
	PublicKeyPath     string
	AccessExpiry      time.Duration
	RefreshExpiry     time.Duration
	Issuer            string
	Audiences         []string
	SuperAdminAudience string
}

type RateLimitConfig struct {
	PerSecond float64
	Burst     int
}

type LogConfig struct {
	Level  string
	Format string
}

type SyncConfig struct {
	MaxBatchSize       int
	MaxClockDriftMins  int
}

type SuperAdminBootstrap struct {
	Email    string
	Password string
}

// TLSConfig contiene las rutas al certificado y clave privada para TLS.
// Si están vacías, el servidor arranca en HTTP (desarrollo).
// En producción deben apuntar a los certificados Let's Encrypt o de la CA corporativa.
type TLSConfig struct {
	CertPath string // TLS_CERT_PATH: ruta al certificado PEM (fullchain)
	KeyPath  string // TLS_KEY_PATH: ruta a la clave privada PEM
}

// Load carga la configuración desde variables de entorno.
// Falla rápido si faltan variables obligatorias.
func Load() (*Config, error) {
	cfg := &Config{}

	cfg.App = AppConfig{
		Env:    getEnv("APP_ENV", "development"),
		Port:   getEnv("APP_PORT", "8080"),
		Host:   getEnv("APP_HOST", "0.0.0.0"),
		Domain: getEnv("APP_DOMAIN", "localhost"),
	}

	dbUser := requireEnv("DB_USER")
	dbPass := requireEnv("DB_PASSWORD")
	dbHost := getEnv("DB_HOST", "localhost")
	dbPort := getEnv("DB_PORT", "5432")
	dbName := requireEnv("DB_NAME")
	maxConns := parseInt32(getEnv("DB_MAX_CONNS", "25"))
	minConns := parseInt32(getEnv("DB_MIN_CONNS", "5"))
	// La API se conecta con el rol de aplicación (omniserv_app), nunca con el
	// superusuario de migraciones: si no, la RLS no aplica (hallazgo C1).
	appUser := getEnv("DB_APP_USER", "")
	appPass := getEnv("DB_APP_PASSWORD", "")
	fallback := false
	if appUser == "" {
		appUser, appPass, fallback = dbUser, dbPass, true
	}

	dsn := func(u, pw string) string {
		return fmt.Sprintf("postgres://%s:%s@%s:%s/%s?sslmode=disable",
			url.QueryEscape(u), url.QueryEscape(pw), dbHost, dbPort, dbName)
	}
	cfg.Database = DatabaseConfig{
		User:            appUser,
		Password:        appPass,
		Host:            dbHost,
		Port:            dbPort,
		Name:            dbName,
		MaxConns:        maxConns,
		MinConns:        minConns,
		DSN:             dsn(appUser, appPass),
		AdminDSN:        dsn(dbUser, dbPass),
		AppUserFallback: fallback,
	}

	redisHost := getEnv("REDIS_HOST", "localhost")
	redisPort := getEnv("REDIS_PORT", "6379")
	redisDB := parseInt(getEnv("REDIS_DB", "0"))
	cfg.Redis = RedisConfig{
		Host:     redisHost,
		Port:     redisPort,
		Password: getEnv("REDIS_PASSWORD", ""),
		DB:       redisDB,
		Addr:     fmt.Sprintf("%s:%s", redisHost, redisPort),
	}

	accessMins, _ := strconv.Atoi(getEnv("JWT_ACCESS_EXPIRY_MINUTES", "10"))
	refreshDays, _ := strconv.Atoi(getEnv("JWT_REFRESH_EXPIRY_DAYS", "30"))
	audiences := strings.Split(getEnv("JWT_AUDIENCES", "web,pos,mobile"), ",")

	cfg.JWT = JWTConfig{
		PrivateKeyPath:     requireEnv("JWT_PRIVATE_KEY_PATH"),
		PublicKeyPath:      requireEnv("JWT_PUBLIC_KEY_PATH"),
		AccessExpiry:       time.Duration(accessMins) * time.Minute,
		RefreshExpiry:      time.Duration(refreshDays) * 24 * time.Hour,
		Issuer:             getEnv("JWT_ISSUER", "omniserv"),
		Audiences:          audiences,
		SuperAdminAudience: getEnv("JWT_SUPERADMIN_AUDIENCE", "omniserv-admin"),
	}

	ratePS, _ := strconv.ParseFloat(getEnv("RATE_LIMIT_PER_SECOND", "20"), 64)
	rateBurst, _ := strconv.Atoi(getEnv("RATE_LIMIT_BURST", "50"))
	cfg.RateLimit = RateLimitConfig{
		PerSecond: ratePS,
		Burst:     rateBurst,
	}

	cfg.Log = LogConfig{
		Level:  getEnv("LOG_LEVEL", "info"),
		Format: getEnv("LOG_FORMAT", "json"),
	}

	maxBatch, _ := strconv.Atoi(getEnv("SYNC_MAX_BATCH_SIZE", "500"))
	maxDrift, _ := strconv.Atoi(getEnv("SYNC_MAX_CLOCK_DRIFT_MINUTES", "10"))
	cfg.Sync = SyncConfig{
		MaxBatchSize:      maxBatch,
		MaxClockDriftMins: maxDrift,
	}

	cfg.SuperAdmin = SuperAdminBootstrap{
		Email:    getEnv("SUPERADMIN_EMAIL", ""),
		Password: getEnv("SUPERADMIN_PASSWORD", ""),
	}

	cfg.TLS = TLSConfig{
		CertPath: getEnv("TLS_CERT_PATH", ""),
		KeyPath:  getEnv("TLS_KEY_PATH", ""),
	}

	cfg.EncryptKey = getEnv("APP_ENCRYPT_KEY", "")

	// ─── Validación de seguridad en producción ──────────────────────────────────────────
	if !cfg.App.IsDevelopment() {
		if cfg.Database.AppUserFallback {
			return nil, fmt.Errorf("inseguro: DB_APP_USER y DB_APP_PASSWORD son obligatorios en producción (la API no puede usar el usuario de migraciones)")
		}
		if cfg.Database.Password == "omniserv_dev_password" {
			return nil, fmt.Errorf("inseguro: no se permite la contraseña de base de datos por defecto en producción")
		}
		if cfg.SuperAdmin.Password == "SuperAdmin2026!" {
			return nil, fmt.Errorf("inseguro: no se permite la contraseña de superadmin por defecto en producción")
		}
		if cfg.App.Domain == "localhost" || cfg.App.Domain == "" {
			return nil, fmt.Errorf("inseguro: APP_DOMAIN debe estar configurado para TLS y CORS en producción")
		}
		// TLS obligatorio en producción
		if cfg.TLS.CertPath == "" || cfg.TLS.KeyPath == "" {
			return nil, fmt.Errorf("inseguro: TLS_CERT_PATH y TLS_KEY_PATH son obligatorios en producción")
		}
		// Clave de cifrado PII obligatoria en producción
		if len(cfg.EncryptKey) < 32 {
			return nil, fmt.Errorf("inseguro: APP_ENCRYPT_KEY debe tener al menos 32 caracteres en producción")
		}
	}

	return cfg, nil
}

func (c *AppConfig) IsDevelopment() bool {
	return c.Env == "development"
}

func (c *AppConfig) Addr() string {
	return fmt.Sprintf("%s:%s", c.Host, c.Port)
}

// ─── Helpers ─────────────────────────────────────────────────────────────────

func getEnv(key, defaultVal string) string {
	if v := os.Getenv(key); v != "" {
		return v
	}
	return defaultVal
}

func requireEnv(key string) string {
	v := os.Getenv(key)
	if v == "" {
		panic(fmt.Sprintf("variable de entorno requerida no configurada: %s", key))
	}
	return v
}

func parseInt32(s string) int32 {
	n, _ := strconv.ParseInt(s, 10, 32)
	return int32(n)
}

func parseInt(s string) int {
	n, _ := strconv.Atoi(s)
	return n
}
