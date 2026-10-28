package billing

import (
	"context"
	"crypto/hmac"
	"crypto/sha256"
	"encoding/hex"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"

	"github.com/labstack/echo/v4"
	"go.uber.org/zap"

	"github.com/ariel/omniserv-api/internal/platform/ratelimit"
)

func testService(gw Gateway) *Service {
	return New(Options{
		Store:     NewMemStore(),
		Gateway:   gw,
		Pepper:    "pepper-de-prueba-con-32-caracteres-min",
		SealKey:   deriveKey("llave-de-prueba"),
		DevMode:   gw == nil,
		Log:       zap.NewNop(),
		PublicURL: "http://localhost:5173",
	})
}

func postJSON(e *echo.Echo, path, body string) *httptest.ResponseRecorder {
	req := httptest.NewRequest(http.MethodPost, path, strings.NewReader(body))
	req.Header.Set(echo.HeaderContentType, echo.MIMEApplicationJSON)
	rec := httptest.NewRecorder()
	e.ServeHTTP(rec, req)
	return rec
}

func TestDevCheckoutProvisionsOnceAndRevealsOnce(t *testing.T) {
	e := echo.New()
	svc := testService(nil)
	svc.RegisterRoutes(e.Group("/api/v1"), ratelimit.NewMemory())

	rec := postJSON(e, "/api/v1/billing/checkout", `{
		"email": "duena@taller.test",
		"owner_name": "Ana García",
		"business_name": "Taller García",
		"billing": "monthly",
		"scale_tier": "emprendedor",
		"users": 1,
		"branches": 1
	}`)
	if rec.Code != http.StatusCreated {
		t.Fatalf("checkout %d %s", rec.Code, rec.Body.String())
	}
	var created checkoutRes
	if err := json.Unmarshal(rec.Body.Bytes(), &created); err != nil {
		t.Fatal(err)
	}
	if !created.DevMode || created.InitPoint != "" || created.AmountCents != 28884 {
		t.Fatalf("respuesta inesperada: %+v", created)
	}

	rec = postJSON(e, "/api/v1/billing/dev/approve", `{"order_id":"`+created.OrderID+`","claim_token":"`+created.ClaimToken+`"}`)
	if rec.Code != http.StatusOK {
		t.Fatalf("approve %d %s", rec.Code, rec.Body.String())
	}
	rec = postJSON(e, "/api/v1/billing/dev/approve", `{"order_id":"`+created.OrderID+`","claim_token":"`+created.ClaimToken+`"}`)
	if rec.Code != http.StatusOK {
		t.Fatalf("segunda aprobación %d %s", rec.Code, rec.Body.String())
	}

	req := httptest.NewRequest(http.MethodGet, "/api/v1/billing/orders/"+created.OrderID+"?claim="+created.ClaimToken, nil)
	rec = httptest.NewRecorder()
	e.ServeHTTP(rec, req)
	if rec.Code != http.StatusOK {
		t.Fatalf("reveal %d %s", rec.Code, rec.Body.String())
	}
	var first struct {
		Status      string `json:"status"`
		Credentials *struct {
			Password       string `json:"password"`
			ActivationCode string `json:"activation_code"`
		} `json:"credentials"`
	}
	if err := json.Unmarshal(rec.Body.Bytes(), &first); err != nil {
		t.Fatal(err)
	}
	if first.Status != "provisioned" || first.Credentials == nil || first.Credentials.Password == "" || !strings.HasPrefix(first.Credentials.ActivationCode, "OMNI-") {
		t.Fatalf("credenciales: %+v", first)
	}

	rec = httptest.NewRecorder()
	e.ServeHTTP(rec, req)
	var second struct {
		Credentials *struct {
			Password string `json:"password"`
		} `json:"credentials"`
	}
	if err := json.Unmarshal(rec.Body.Bytes(), &second); err != nil {
		t.Fatal(err)
	}
	if second.Credentials != nil {
		t.Fatal("las credenciales se mostraron dos veces")
	}
}

func TestCheckoutRejectsFreePlan(t *testing.T) {
	e := echo.New()
	svc := testService(nil)
	svc.RegisterRoutes(e.Group("/api/v1"), ratelimit.NewMemory())
	rec := postJSON(e, "/api/v1/billing/checkout", `{
		"email": "a@b.co",
		"owner_name": "Ana",
		"business_name": "Ana",
		"billing": "monthly",
		"scale_tier": "alacarta",
		"users": 1,
		"branches": 1
	}`)
	if rec.Code != http.StatusBadRequest {
		t.Fatalf("se esperaba 400, obtuvo %d %s", rec.Code, rec.Body.String())
	}
}

type stubGateway struct {
	pay Payment
}

func (s stubGateway) CreatePreference(context.Context, Preference) (string, string, error) {
	return "pref-1", "https://mercadopago.test/checkout", nil
}

func (s stubGateway) GetPayment(_ context.Context, id string) (Payment, error) {
	p := s.pay
	if p.ID == "" {
		p.ID = id
	}
	return p, nil
}

func TestWebhookProvisionsApprovedPayment(t *testing.T) {
	e := echo.New()
	store := NewMemStore()
	svc := New(Options{
		Store: store, Gateway: stubGateway{}, WebhookSecret: "secreto-webhook",
		Pepper: "pepper-de-prueba-con-32-caracteres-min", SealKey: deriveKey("llave-de-prueba"),
		PublicURL: "https://app.ejemplo.test", Log: zap.NewNop(),
	})
	svc.RegisterRoutes(e.Group("/api/v1"), ratelimit.NewMemory())

	rec := postJSON(e, "/api/v1/billing/checkout", `{
		"email": "duena@taller.test",
		"owner_name": "Ana García",
		"business_name": "Taller García",
		"billing": "monthly",
		"scale_tier": "emprendedor",
		"users": 1,
		"branches": 1,
		"service_ids": ["caja"]
	}`)
	if rec.Code != http.StatusCreated {
		t.Fatalf("checkout %d %s", rec.Code, rec.Body.String())
	}
	var created checkoutRes
	if err := json.Unmarshal(rec.Body.Bytes(), &created); err != nil {
		t.Fatal(err)
	}
	if created.DevMode || created.InitPoint == "" {
		t.Fatalf("debía salir a Mercado Pago: %+v", created)
	}
	svc.gateway = stubGateway{pay: Payment{
		Status: "approved", AmountCents: created.AmountCents, Currency: "MXN",
		ExternalReference: created.OrderID,
	}}

	dataID := "999"
	ts := "1700000000"
	manifest := "id:" + dataID + ";request-id:req-9;ts:" + ts + ";"
	mac := hmac.New(sha256.New, []byte("secreto-webhook"))
	mac.Write([]byte(manifest))
	req := httptest.NewRequest(http.MethodPost, "/api/v1/billing/webhook", strings.NewReader(`{"type":"payment","data":{"id":"999"}}`))
	req.Header.Set("Content-Type", "application/json")
	req.Header.Set("x-request-id", "req-9")
	req.Header.Set("x-signature", "ts="+ts+",v1="+hex.EncodeToString(mac.Sum(nil)))
	rec = httptest.NewRecorder()
	e.ServeHTTP(rec, req)
	if rec.Code != http.StatusOK {
		t.Fatalf("webhook %d %s", rec.Code, rec.Body.String())
	}

	order, err := store.Load(context.Background(), created.OrderID)
	if err != nil || order.Status != "provisioned" {
		t.Fatalf("pedido %s err %v", order.Status, err)
	}

	req = httptest.NewRequest(http.MethodPost, "/api/v1/billing/webhook", strings.NewReader(`{"type":"payment","data":{"id":"999"}}`))
	req.Header.Set("x-signature", "ts=1,v1=00")
	rec = httptest.NewRecorder()
	e.ServeHTTP(rec, req)
	if rec.Code != http.StatusUnauthorized {
		t.Fatalf("firma mala %d", rec.Code)
	}
}
