package billing

import (
	"bytes"
	"context"
	"crypto/hmac"
	"crypto/sha256"
	"encoding/hex"
	"encoding/json"
	"fmt"
	"io"
	"net/http"
	"net/url"
	"strconv"
	"strings"
	"time"
)

// Payment es el cobro confirmado por Mercado Pago.
type Payment struct {
	ID                string
	Status            string
	AmountCents       int
	Currency          string
	ExternalReference string
}

// Gateway crea preferencias y consulta pagos. Los tests usan un doble.
type Gateway interface {
	CreatePreference(ctx context.Context, p Preference) (id, initPoint string, err error)
	GetPayment(ctx context.Context, id string) (Payment, error)
}

// Preference es el cobro que se abre en Checkout Pro.
type Preference struct {
	Title           string
	AmountCents     int
	ExternalRef     string
	NotificationURL string
	SuccessURL      string
	FailureURL      string
	PendingURL      string
	PayerEmail      string
}

// MPClient habla con la API de Mercado Pago.
type MPClient struct {
	Token   string
	BaseURL string
	HTTP    *http.Client
}

func (c *MPClient) client() *http.Client {
	if c.HTTP != nil {
		return c.HTTP
	}
	return &http.Client{Timeout: 12 * time.Second}
}

func (c *MPClient) base() string {
	if c.BaseURL != "" {
		return strings.TrimRight(c.BaseURL, "/")
	}
	return "https://api.mercadopago.com"
}

func (c *MPClient) CreatePreference(ctx context.Context, p Preference) (string, string, error) {
	body := map[string]any{
		"items": []map[string]any{{
			"title":       p.Title,
			"quantity":    1,
			"currency_id": "MXN",
			"unit_price":  json.Number(fmt.Sprintf("%d.%02d", p.AmountCents/100, p.AmountCents%100)),
		}},
		"external_reference": p.ExternalRef,
		"notification_url":   p.NotificationURL,
		"back_urls": map[string]string{
			"success": p.SuccessURL,
			"failure": p.FailureURL,
			"pending": p.PendingURL,
		},
		"auto_return": "approved",
		"payer":       map[string]string{"email": p.PayerEmail},
		"metadata":    map[string]string{"order_id": p.ExternalRef},
	}
	raw, err := json.Marshal(body)
	if err != nil {
		return "", "", err
	}
	req, err := http.NewRequestWithContext(ctx, http.MethodPost, c.base()+"/checkout/preferences", bytes.NewReader(raw))
	if err != nil {
		return "", "", err
	}
	req.Header.Set("Authorization", "Bearer "+c.Token)
	req.Header.Set("Content-Type", "application/json")
	res, err := c.client().Do(req)
	if err != nil {
		return "", "", err
	}
	defer res.Body.Close()
	payload, _ := io.ReadAll(io.LimitReader(res.Body, 1<<20))
	if res.StatusCode < 200 || res.StatusCode >= 300 {
		return "", "", fmt.Errorf("mercadopago preferencia: %s", res.Status)
	}
	var out struct {
		ID        string `json:"id"`
		InitPoint string `json:"init_point"`
	}
	if err := json.Unmarshal(payload, &out); err != nil {
		return "", "", err
	}
	if out.ID == "" || out.InitPoint == "" {
		return "", "", fmt.Errorf("mercadopago no devolvió init_point")
	}
	return out.ID, out.InitPoint, nil
}

func (c *MPClient) GetPayment(ctx context.Context, id string) (Payment, error) {
	req, err := http.NewRequestWithContext(ctx, http.MethodGet, c.base()+"/v1/payments/"+url.PathEscape(id), nil)
	if err != nil {
		return Payment{}, err
	}
	req.Header.Set("Authorization", "Bearer "+c.Token)
	res, err := c.client().Do(req)
	if err != nil {
		return Payment{}, err
	}
	defer res.Body.Close()
	payload, _ := io.ReadAll(io.LimitReader(res.Body, 1<<20))
	if res.StatusCode < 200 || res.StatusCode >= 300 {
		return Payment{}, fmt.Errorf("mercadopago pago: %s", res.Status)
	}
	var out struct {
		ID                json.RawMessage `json:"id"`
		Status            string          `json:"status"`
		TransactionAmount float64         `json:"transaction_amount"`
		CurrencyID        string          `json:"currency_id"`
		ExternalReference string          `json:"external_reference"`
	}
	if err := json.Unmarshal(payload, &out); err != nil {
		return Payment{}, err
	}
	return Payment{
		ID:                rawID(out.ID),
		Status:            out.Status,
		AmountCents:       roundHalfUp(out.TransactionAmount * 100),
		Currency:          out.CurrencyID,
		ExternalReference: out.ExternalReference,
	}, nil
}

func rawID(raw json.RawMessage) string {
	s := strings.Trim(string(raw), `"`)
	return s
}

// VerifyWebhookSignature comprueba x-signature de Mercado Pago.
// El manifiesto es id:<data.id>;request-id:<x-request-id>;ts:<ts>;
// Si data.id es alfanumérico, Mercado Pago lo firma en minúsculas.
func VerifyWebhookSignature(secret, dataID, requestID, signatureHeader string) bool {
	if secret == "" || signatureHeader == "" || dataID == "" {
		return false
	}
	var ts, v1 string
	for _, part := range strings.Split(signatureHeader, ",") {
		k, val, ok := strings.Cut(strings.TrimSpace(part), "=")
		if !ok {
			continue
		}
		switch k {
		case "ts":
			ts = val
		case "v1":
			v1 = val
		}
	}
	if ts == "" || v1 == "" {
		return false
	}
	if _, err := strconv.ParseInt(ts, 10, 64); err != nil {
		return false
	}
	id := dataID
	if !isDigits(id) {
		id = strings.ToLower(id)
	}
	manifest := "id:" + id + ";request-id:" + requestID + ";ts:" + ts + ";"
	mac := hmac.New(sha256.New, []byte(secret))
	mac.Write([]byte(manifest))
	got, err := hex.DecodeString(v1)
	if err != nil {
		return false
	}
	return hmac.Equal(mac.Sum(nil), got)
}

func isDigits(s string) bool {
	if s == "" {
		return false
	}
	for _, r := range s {
		if r < '0' || r > '9' {
			return false
		}
	}
	return true
}
