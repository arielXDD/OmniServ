// Package push guarda las suscripciones a notificaciones de la PWA y las envía (PWA.7, C10).
//
//	GET    /push/clave         llave pública VAPID (sin sesión; 503 si no está configurado)
//	POST   /push/suscripciones guarda la suscripción de este navegador para el usuario
//	DELETE /push/suscripciones la borra (al desactivar o cerrar sesión)
//	POST   /push/prueba        manda "OmniServ · <negocio>" a los navegadores del usuario
//
// Además, el módulo de sitios llama a AvisarSolicitudSitio cuando un cliente manda una
// solicitud desde el sitio publicado: llega una notificación a dueños y administradores.
package push

import (
	"context"
	"errors"
	"net/http"
	"strings"
	"time"

	"github.com/jackc/pgx/v5"
	"github.com/labstack/echo/v5"
	"go.uber.org/zap"

	"github.com/ariel/omniserv-api/internal/platform/db"
	"github.com/ariel/omniserv-api/internal/platform/middleware"
	"github.com/ariel/omniserv-api/internal/platform/ratelimit"
	"github.com/ariel/omniserv-api/internal/platform/webpush"
)

type Service struct {
	db     *db.Pool
	log    *zap.Logger
	sender *webpush.Sender // nil si no hay llaves VAPID
	appURL string          // a dónde lleva la notificación al tocarla
}

// NewService: sender puede ser nil (push desactivado); las rutas responden 503.
func NewService(pool *db.Pool, sender *webpush.Sender, appURL string, log *zap.Logger) *Service {
	return &Service{db: pool, log: log.Named("push"), sender: sender, appURL: appURL}
}

func (s *Service) RegisterRoutes(g *echo.Group, authMW, tenantMW echo.MiddlewareFunc, rl ratelimit.Limiter) {
	g.GET("/push/clave", s.handleClave)
	grp := g.Group("/push", authMW, tenantMW)
	grp.POST("/suscripciones", s.handleSuscribir)
	grp.DELETE("/suscripciones", s.handleDesuscribir)
	prueba := ratelimit.Middleware(rl, s.log, "push_prueba",
		ratelimit.Rule{Name: "usuario", Limit: 5, Window: 10 * time.Minute, Key: ratelimit.ByContext(string(middleware.CtxUserID))})
	grp.POST("/prueba", s.handlePrueba, prueba)
}

var errSinPush = echo.NewHTTPError(http.StatusServiceUnavailable, "las notificaciones no están configuradas en este servidor")

func (s *Service) handleClave(c *echo.Context) error {
	if s.sender == nil {
		return errSinPush
	}
	return c.JSON(http.StatusOK, map[string]string{"public_key": s.sender.PublicKey})
}

type suscripcionReq struct {
	Endpoint string `json:"endpoint"`
	Keys     struct {
		P256dh string `json:"p256dh"`
		Auth   string `json:"auth"`
	} `json:"keys"`
}

func (s *Service) handleSuscribir(c *echo.Context) error {
	if s.sender == nil {
		return errSinPush
	}
	var req suscripcionReq
	if err := c.Bind(&req); err != nil {
		return echo.NewHTTPError(http.StatusBadRequest, "suscripción no válida")
	}
	if !webpush.ValidEndpoint(req.Endpoint) {
		return echo.NewHTTPError(http.StatusUnprocessableEntity, "servicio de notificaciones no reconocido")
	}
	// Se valida que las llaves sirvan cifrando un mensaje vacío (no se envía).
	if _, err := webpush.Encrypt(webpush.Subscription{Endpoint: req.Endpoint, P256dh: req.Keys.P256dh, Auth: req.Keys.Auth}, []byte("{}")); err != nil {
		return echo.NewHTTPError(http.StatusUnprocessableEntity, "llaves de la suscripción no válidas")
	}
	ctx := c.Request().Context()
	tenantID, userID := middleware.GetTenantID(c), middleware.GetUserID(c)
	ua := c.Request().UserAgent()
	if len(ua) > 200 {
		ua = ua[:200]
	}
	err := s.db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error {
		_, err := tx.Exec(ctx, `
			INSERT INTO push_subscriptions (tenant_id, user_id, endpoint, p256dh, auth, user_agent)
			VALUES ($1, $2, $3, $4, $5, $6)
			ON CONFLICT (endpoint) DO UPDATE
			   SET user_id = EXCLUDED.user_id, p256dh = EXCLUDED.p256dh, auth = EXCLUDED.auth,
			       user_agent = EXCLUDED.user_agent, created_at = now()
			 WHERE push_subscriptions.tenant_id = EXCLUDED.tenant_id`,
			tenantID, userID, req.Endpoint, req.Keys.P256dh, req.Keys.Auth, ua)
		return err
	})
	if err != nil {
		// El mismo navegador suscrito antes en otro negocio: la RLS no deja tocar esa fila.
		s.log.Warn("guardar suscripción", zap.Error(err))
		return echo.NewHTTPError(http.StatusConflict, "este navegador ya recibe avisos de otro negocio; desactívalos allá primero")
	}
	return c.JSON(http.StatusCreated, map[string]bool{"ok": true})
}

func (s *Service) handleDesuscribir(c *echo.Context) error {
	var req suscripcionReq
	if err := c.Bind(&req); err != nil || req.Endpoint == "" {
		return echo.NewHTTPError(http.StatusBadRequest, "falta el endpoint")
	}
	ctx := c.Request().Context()
	tenantID, userID := middleware.GetTenantID(c), middleware.GetUserID(c)
	err := s.db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error {
		_, err := tx.Exec(ctx, `DELETE FROM push_subscriptions WHERE tenant_id = $1 AND user_id = $2 AND endpoint = $3`,
			tenantID, userID, req.Endpoint)
		return err
	})
	if err != nil {
		s.log.Error("borrar suscripción", zap.Error(err))
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo desactivar")
	}
	return c.NoContent(http.StatusNoContent)
}

type destino struct {
	id  string
	sub webpush.Subscription
}

// enviar manda el mensaje a cada suscripción y borra las vencidas. Devuelve cuántas llegaron.
func (s *Service) enviar(ctx context.Context, tenantID string, subs []destino, msg webpush.Message) int {
	ok := 0
	var vencidas []string
	for _, d := range subs {
		err := s.sender.Send(ctx, d.sub, msg)
		switch {
		case err == nil:
			ok++
		case errors.Is(err, webpush.ErrGone):
			vencidas = append(vencidas, d.id)
		default:
			s.log.Warn("enviar push", zap.Error(err))
		}
	}
	if len(vencidas) > 0 {
		_ = s.db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error {
			_, err := tx.Exec(ctx, `DELETE FROM push_subscriptions WHERE tenant_id = $1 AND id = ANY($2::uuid[])`, tenantID, vencidas)
			return err
		})
	}
	return ok
}

func leerDestinos(ctx context.Context, tx pgx.Tx, query string, args ...any) ([]destino, error) {
	rows, err := tx.Query(ctx, query, args...)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	var out []destino
	for rows.Next() {
		var d destino
		if err := rows.Scan(&d.id, &d.sub.Endpoint, &d.sub.P256dh, &d.sub.Auth); err != nil {
			return nil, err
		}
		out = append(out, d)
	}
	return out, rows.Err()
}

func (s *Service) handlePrueba(c *echo.Context) error {
	if s.sender == nil {
		return errSinPush
	}
	ctx := c.Request().Context()
	tenantID, userID := middleware.GetTenantID(c), middleware.GetUserID(c)
	var negocio string
	var subs []destino
	err := s.db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error {
		if err := tx.QueryRow(ctx, `SELECT name FROM tenants WHERE id = $1`, tenantID).Scan(&negocio); err != nil {
			return err
		}
		var err error
		subs, err = leerDestinos(ctx, tx,
			`SELECT id::text, endpoint, p256dh, auth FROM push_subscriptions WHERE tenant_id = $1 AND user_id = $2`, tenantID, userID)
		return err
	})
	if err != nil {
		s.log.Error("push de prueba", zap.Error(err))
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo enviar la prueba")
	}
	if len(subs) == 0 {
		return echo.NewHTTPError(http.StatusNotFound, "activa primero las notificaciones en este navegador")
	}
	enviadas := s.enviar(ctx, tenantID, subs, webpush.Message{
		Title: "OmniServ · " + negocio,
		Body:  "Las notificaciones de tu punto de venta están activas.",
		URL:   s.appURL,
		Tag:   "omniserv-prueba",
	})
	return c.JSON(http.StatusOK, map[string]int{"enviadas": enviadas, "suscripciones": len(subs)})
}

// AvisarSolicitudSitio avisa a dueños y administradores que llegó una solicitud desde su
// sitio publicado. Corre en segundo plano: nunca retrasa ni hace fallar la solicitud.
func (s *Service) AvisarSolicitudSitio(slug, tipo, nombre string) {
	if s == nil || s.sender == nil {
		return
	}
	go func() {
		ctx, cancel := context.WithTimeout(context.Background(), 30*time.Second)
		defer cancel()
		var tenantID *string
		if err := s.db.WithNoTenant(ctx, func(tx pgx.Tx) error {
			return tx.QueryRow(ctx, `SELECT push_tenant_por_sitio($1)::text`, slug).Scan(&tenantID)
		}); err != nil || tenantID == nil {
			return
		}
		var subs []destino
		err := s.db.WithTenant(ctx, *tenantID, func(tx pgx.Tx) error {
			var err error
			subs, err = leerDestinos(ctx, tx, `
				SELECT p.id::text, p.endpoint, p.p256dh, p.auth
				  FROM push_subscriptions p
				  JOIN users u ON u.id = p.user_id AND u.tenant_id = p.tenant_id
				 WHERE p.tenant_id = $1 AND u.role IN ('owner', 'admin')
				   AND u.status = 'active' AND u.deleted_at IS NULL`, *tenantID)
			return err
		})
		if err != nil || len(subs) == 0 {
			return
		}
		quien := strings.TrimSpace(nombre)
		if len([]rune(quien)) > 40 {
			quien = string([]rune(quien)[:40]) + "…"
		}
		s.enviar(ctx, *tenantID, subs, webpush.Message{
			Title: "OmniServ · Nueva solicitud en tu sitio",
			Body:  quien + " te mandó una solicitud de " + tipo + ". Ábrela en Sitio web.",
			URL:   s.appURL,
			Tag:   "omniserv-solicitud",
		})
	}()
}
