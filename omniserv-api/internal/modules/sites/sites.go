// Package sites guarda y publica el sitio web de cada negocio (editor por bloques), sus imágenes y
// las solicitudes que mandan los clientes desde los formularios del sitio publicado.
package sites

import (
	"encoding/json"
	"errors"
	"io"
	"net/http"
	"regexp"
	"strings"
	"time"

	"github.com/ariel/omniserv-api/internal/platform/db"
	"github.com/ariel/omniserv-api/internal/platform/middleware"
	"github.com/ariel/omniserv-api/internal/platform/ratelimit"
	"github.com/jackc/pgx/v5"
	"github.com/labstack/echo/v5"
	"go.uber.org/zap"
)

const (
	maxPageBytes  = 512 << 10
	maxAssetBytes = 2 << 20
)

var (
	reSlug = regexp.MustCompile(`^[a-z0-9][a-z0-9-]{1,62}$`)
	reUUID = regexp.MustCompile(`^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$`)
	kinds  = map[string]bool{"contacto": true, "pedido": true, "apartado": true, "cotizacion": true, "reserva": true}
)

type Service struct {
	db     *db.Pool
	log    *zap.Logger
	avisos Avisador
}

// Avisador recibe cada solicitud nueva del sitio publicado (PWA.7: notificación push al
// dueño). Debe volver de inmediato; el envío corre en segundo plano.
type Avisador interface {
	AvisarSolicitudSitio(slug, tipo, nombre string)
}

func NewService(pool *db.Pool, log *zap.Logger) *Service {
	return &Service{db: pool, log: log.Named("sites")}
}

// ConAvisos conecta las notificaciones de solicitudes nuevas.
func (s *Service) ConAvisos(a Avisador) *Service {
	s.avisos = a
	return s
}

func (s *Service) RegisterRoutes(g *echo.Group, authMW, tenantMW echo.MiddlewareFunc, rl ratelimit.Limiter) {
	// Edición: dueño o administrador de un negocio con el módulo Escaparate.
	own := g.Group("/site", authMW, tenantMW, middleware.RBAC("owner", "admin"), middleware.RequireModule("escaparate"))
	own.GET("", s.getSite)
	own.PUT("", s.saveDraft)
	own.POST("/publish", s.publish)
	own.DELETE("/publish", s.unpublish)
	own.POST("/assets", s.uploadAsset)
	own.GET("/requests", s.listRequests)
	own.PATCH("/requests/:id", s.updateRequest)

	// Público: lectura del sitio publicado, sus imágenes y alta de solicitudes con límite por IP.
	readLimit := ratelimit.Middleware(rl, s.log, "site_public_read",
		ratelimit.Rule{Name: "ip", Limit: 240, Window: time.Minute, Key: ratelimit.ByIP})
	sendLimit := ratelimit.Middleware(rl, s.log, "site_public_request",
		ratelimit.Rule{Name: "ip", Limit: 8, Window: 10 * time.Minute, Key: ratelimit.ByIP})
	g.GET("/public/sites/:slug", s.publicGet, readLimit)
	g.GET("/public/assets/:id", s.publicAsset, readLimit)
	g.POST("/public/sites/:slug/requests", s.publicRequest, sendLimit)
}

type siteInfo struct {
	Slug        string          `json:"slug"`
	Draft       json.RawMessage `json:"draft"`
	Published   bool            `json:"published"`
	PublishedAt *time.Time      `json:"published_at"`
	UpdatedAt   *time.Time      `json:"updated_at"`
}

func (s *Service) getSite(c *echo.Context) error {
	ctx := c.Request().Context()
	tenantID := middleware.GetTenantID(c)
	var info siteInfo
	err := s.db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error {
		if err := tx.QueryRow(ctx, `SELECT slug FROM tenants WHERE id = $1`, tenantID).Scan(&info.Slug); err != nil {
			return err
		}
		err := tx.QueryRow(ctx,
			`SELECT draft, published IS NOT NULL, published_at, updated_at FROM tenant_sites WHERE tenant_id = $1`, tenantID,
		).Scan(&info.Draft, &info.Published, &info.PublishedAt, &info.UpdatedAt)
		if errors.Is(err, pgx.ErrNoRows) {
			return nil
		}
		return err
	})
	if err != nil {
		s.log.Error("leer sitio", zap.Error(err))
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo leer el sitio")
	}
	return c.JSON(http.StatusOK, info)
}

func readBody(c *echo.Context, limit int64) ([]byte, error) {
	return io.ReadAll(http.MaxBytesReader(nil, c.Request().Body, limit))
}

func (s *Service) saveDraft(c *echo.Context) error {
	raw, err := readBody(c, maxPageBytes)
	if err != nil {
		return echo.NewHTTPError(http.StatusRequestEntityTooLarge, "el sitio pesa demasiado: usa imágenes subidas, no pegadas")
	}
	page, err := ParsePage(raw)
	if err != nil {
		return echo.NewHTTPError(http.StatusUnprocessableEntity, err.Error())
	}
	ctx := c.Request().Context()
	tenantID, userID := middleware.GetTenantID(c), middleware.GetUserID(c)
	err = s.db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error {
		_, err := tx.Exec(ctx, `
			INSERT INTO tenant_sites (tenant_id, draft, updated_at, updated_by) VALUES ($1, $2, now(), $3)
			ON CONFLICT (tenant_id) DO UPDATE SET draft = EXCLUDED.draft, updated_at = now(), updated_by = EXCLUDED.updated_by`,
			tenantID, page, userID)
		return err
	})
	if err != nil {
		s.log.Error("guardar sitio", zap.Error(err))
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo guardar el sitio")
	}
	return c.NoContent(http.StatusNoContent)
}

func (s *Service) publish(c *echo.Context) error {
	ctx := c.Request().Context()
	tenantID := middleware.GetTenantID(c)
	var at time.Time
	err := s.db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error {
		var draft []byte
		if err := tx.QueryRow(ctx, `SELECT draft FROM tenant_sites WHERE tenant_id = $1 FOR UPDATE`, tenantID).Scan(&draft); err != nil {
			return err
		}
		// Se vuelve a validar al publicar: lo publicado siempre pasó por la validación vigente.
		page, err := ParsePage(draft)
		if err != nil {
			return &echo.HTTPError{Code: http.StatusUnprocessableEntity, Message: err.Error()}
		}
		return tx.QueryRow(ctx,
			`UPDATE tenant_sites SET published = $2, published_at = now() WHERE tenant_id = $1 RETURNING published_at`,
			tenantID, page).Scan(&at)
	})
	var he *echo.HTTPError
	switch {
	case errors.As(err, &he):
		return he
	case errors.Is(err, pgx.ErrNoRows):
		return echo.NewHTTPError(http.StatusNotFound, "guarda el sitio antes de publicarlo")
	case err != nil:
		s.log.Error("publicar sitio", zap.Error(err))
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo publicar el sitio")
	}
	return c.JSON(http.StatusOK, map[string]any{"published_at": at})
}

func (s *Service) unpublish(c *echo.Context) error {
	ctx := c.Request().Context()
	tenantID := middleware.GetTenantID(c)
	err := s.db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error {
		_, err := tx.Exec(ctx, `UPDATE tenant_sites SET published = NULL, published_at = NULL WHERE tenant_id = $1`, tenantID)
		return err
	})
	if err != nil {
		s.log.Error("despublicar sitio", zap.Error(err))
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo despublicar el sitio")
	}
	return c.NoContent(http.StatusNoContent)
}

func (s *Service) uploadAsset(c *echo.Context) error {
	fh, err := c.FormFile("file")
	if err != nil {
		return echo.NewHTTPError(http.StatusBadRequest, "falta la imagen")
	}
	if fh.Size <= 0 || fh.Size > maxAssetBytes {
		return echo.NewHTTPError(http.StatusRequestEntityTooLarge, "la imagen debe pesar menos de 2 MB")
	}
	f, err := fh.Open()
	if err != nil {
		return echo.NewHTTPError(http.StatusBadRequest, "no se pudo leer la imagen")
	}
	defer f.Close()
	data, err := io.ReadAll(io.LimitReader(f, maxAssetBytes+1))
	if err != nil || len(data) > maxAssetBytes {
		return echo.NewHTTPError(http.StatusRequestEntityTooLarge, "la imagen debe pesar menos de 2 MB")
	}
	// El tipo se decide por el contenido, no por lo que diga el navegador.
	ctype := http.DetectContentType(data)
	if ctype != "image/webp" && ctype != "image/jpeg" && ctype != "image/png" {
		return echo.NewHTTPError(http.StatusUnsupportedMediaType, "solo se aceptan imágenes WebP, JPEG o PNG")
	}
	ctx := c.Request().Context()
	tenantID, userID := middleware.GetTenantID(c), middleware.GetUserID(c)
	var id string
	err = s.db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error {
		return tx.QueryRow(ctx,
			`INSERT INTO site_assets (tenant_id, content_type, bytes, created_by) VALUES ($1, $2, $3, $4) RETURNING id::text`,
			tenantID, ctype, data, userID).Scan(&id)
	})
	if err != nil {
		s.log.Error("subir imagen", zap.Error(err))
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo guardar la imagen")
	}
	return c.JSON(http.StatusCreated, map[string]string{"id": id, "url": "/api/v1/public/assets/" + id})
}

type request struct {
	ID        string          `json:"id"`
	Kind      string          `json:"kind"`
	Name      string          `json:"name"`
	Contact   string          `json:"contact"`
	Message   string          `json:"message"`
	Payload   json.RawMessage `json:"payload"`
	Status    string          `json:"status"`
	CreatedAt time.Time       `json:"created_at"`
}

func (s *Service) listRequests(c *echo.Context) error {
	ctx := c.Request().Context()
	tenantID := middleware.GetTenantID(c)
	out := []request{}
	err := s.db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error {
		rows, err := tx.Query(ctx, `
			SELECT id::text, kind, name, contact, message, payload, status, created_at
			FROM site_requests WHERE tenant_id = $1 ORDER BY created_at DESC LIMIT 200`, tenantID)
		if err != nil {
			return err
		}
		defer rows.Close()
		for rows.Next() {
			var r request
			if err := rows.Scan(&r.ID, &r.Kind, &r.Name, &r.Contact, &r.Message, &r.Payload, &r.Status, &r.CreatedAt); err != nil {
				return err
			}
			out = append(out, r)
		}
		return rows.Err()
	})
	if err != nil {
		s.log.Error("listar solicitudes", zap.Error(err))
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudieron leer las solicitudes")
	}
	return c.JSON(http.StatusOK, out)
}

func (s *Service) updateRequest(c *echo.Context) error {
	id := c.Param("id")
	var body struct {
		Status string `json:"status"`
	}
	if !reUUID.MatchString(id) || c.Bind(&body) != nil || (body.Status != "nueva" && body.Status != "atendida" && body.Status != "descartada") {
		return echo.NewHTTPError(http.StatusBadRequest, "solicitud o estado no válido")
	}
	ctx := c.Request().Context()
	tenantID := middleware.GetTenantID(c)
	var n int64
	err := s.db.WithTenant(ctx, tenantID, func(tx pgx.Tx) error {
		tag, err := tx.Exec(ctx, `UPDATE site_requests SET status = $3 WHERE id = $1 AND tenant_id = $2`, id, tenantID, body.Status)
		n = tag.RowsAffected()
		return err
	})
	if err != nil {
		s.log.Error("actualizar solicitud", zap.Error(err))
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo actualizar la solicitud")
	}
	if n == 0 {
		return echo.NewHTTPError(http.StatusNotFound, "solicitud no encontrada")
	}
	return c.NoContent(http.StatusNoContent)
}

// ── Público ────────────────────────────────────────────────────────────────

func (s *Service) publicGet(c *echo.Context) error {
	slug := c.Param("slug")
	if !reSlug.MatchString(slug) {
		return echo.NewHTTPError(http.StatusNotFound, "sitio no encontrado")
	}
	ctx := c.Request().Context()
	var page json.RawMessage
	var at time.Time
	err := s.db.WithNoTenant(ctx, func(tx pgx.Tx) error {
		return tx.QueryRow(ctx, `SELECT published, published_at FROM site_public_get($1)`, slug).Scan(&page, &at)
	})
	if errors.Is(err, pgx.ErrNoRows) {
		return echo.NewHTTPError(http.StatusNotFound, "sitio no encontrado")
	}
	if err != nil {
		s.log.Error("sitio público", zap.Error(err))
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo leer el sitio")
	}
	c.Response().Header().Set("Cache-Control", "public, max-age=60")
	return c.JSON(http.StatusOK, map[string]any{"page": page, "published_at": at})
}

func (s *Service) publicAsset(c *echo.Context) error {
	id := c.Param("id")
	if !reUUID.MatchString(id) {
		return echo.NewHTTPError(http.StatusNotFound, "imagen no encontrada")
	}
	ctx := c.Request().Context()
	var ctype string
	var data []byte
	err := s.db.WithNoTenant(ctx, func(tx pgx.Tx) error {
		return tx.QueryRow(ctx, `SELECT content_type, bytes FROM site_public_asset($1::uuid)`, id).Scan(&ctype, &data)
	})
	if errors.Is(err, pgx.ErrNoRows) {
		return echo.NewHTTPError(http.StatusNotFound, "imagen no encontrada")
	}
	if err != nil {
		s.log.Error("imagen pública", zap.Error(err))
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo leer la imagen")
	}
	h := c.Response().Header()
	h.Set("Cache-Control", "public, max-age=31536000, immutable")
	h.Set("X-Content-Type-Options", "nosniff")
	h.Set("Content-Security-Policy", "default-src 'none'")
	return c.Blob(http.StatusOK, ctype, data)
}

type publicReq struct {
	Kind    string         `json:"kind"`
	Name    string         `json:"name"`
	Contact string         `json:"contact"`
	Message string         `json:"message"`
	Payload map[string]any `json:"payload"`
}

func (s *Service) publicRequest(c *echo.Context) error {
	slug := c.Param("slug")
	raw, err := readBody(c, 24<<10)
	var req publicReq
	if err != nil || !reSlug.MatchString(slug) || json.Unmarshal(raw, &req) != nil {
		return echo.NewHTTPError(http.StatusBadRequest, "solicitud no válida")
	}
	req.Name, req.Contact, req.Message = strings.TrimSpace(req.Name), strings.TrimSpace(req.Contact), strings.TrimSpace(req.Message)
	switch {
	case !kinds[req.Kind]:
		return echo.NewHTTPError(http.StatusBadRequest, "tipo de solicitud no válido")
	case len([]rune(req.Name)) < 2 || len([]rune(req.Name)) > 80:
		return echo.NewHTTPError(http.StatusUnprocessableEntity, "escribe tu nombre")
	case len([]rune(req.Contact)) < 3 || len([]rune(req.Contact)) > 120:
		return echo.NewHTTPError(http.StatusUnprocessableEntity, "escribe un teléfono o correo")
	case len([]rune(req.Message)) > 2000 || len(req.Payload) > 50:
		return echo.NewHTTPError(http.StatusUnprocessableEntity, "la solicitud es demasiado larga")
	}
	payload, _ := json.Marshal(req.Payload)
	if req.Payload == nil {
		payload = []byte("{}")
	}
	if len(payload) > 16<<10 {
		return echo.NewHTTPError(http.StatusUnprocessableEntity, "la solicitud es demasiado larga")
	}
	ctx := c.Request().Context()
	var id *string
	err = s.db.WithNoTenant(ctx, func(tx pgx.Tx) error {
		return tx.QueryRow(ctx, `SELECT site_public_request($1, $2, $3, $4, $5, $6)::text`,
			slug, req.Kind, req.Name, req.Contact, req.Message, payload).Scan(&id)
	})
	if err != nil {
		s.log.Error("solicitud pública", zap.Error(err))
		return echo.NewHTTPError(http.StatusInternalServerError, "no se pudo enviar la solicitud")
	}
	if id == nil {
		return echo.NewHTTPError(http.StatusNotFound, "sitio no encontrado")
	}
	folio := strings.ToUpper((*id)[:6])
	if s.avisos != nil {
		s.avisos.AvisarSolicitudSitio(slug, req.Kind, req.Name)
	}
	return c.JSON(http.StatusCreated, map[string]string{"folio": folio})
}
