// Package webpush envía notificaciones Web Push (PWA.7, C10) sin dependencias externas:
//   - VAPID (RFC 8292): el servidor se identifica ante el servicio push del navegador con
//     un JWT ES256 firmado con su llave privada P-256.
//   - Cifrado del mensaje (RFC 8291, "aes128gcm" de RFC 8188): solo el navegador suscrito
//     puede leer el título y el texto; el servicio push (Google, Mozilla, Apple, Microsoft)
//     solo ve bytes cifrados.
//
// Las llaves se generan una vez con `go run ./cmd/vapid` y van en VAPID_PUBLIC_KEY y
// VAPID_PRIVATE_KEY (base64url sin relleno).
package webpush

import (
	"bytes"
	"context"
	"crypto/aes"
	"crypto/cipher"
	"crypto/ecdh"
	"crypto/ecdsa"
	"crypto/elliptic"
	"crypto/hmac"
	"crypto/rand"
	"crypto/sha256"
	"encoding/base64"
	"encoding/binary"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"net/http"
	"net/url"
	"strings"
	"time"
)

var b64 = base64.RawURLEncoding

// ErrGone: el navegador canceló la suscripción (404/410); hay que borrarla.
var ErrGone = errors.New("suscripción vencida")

// Subscription es lo que entrega `pushManager.subscribe()` en el navegador.
type Subscription struct {
	Endpoint string
	P256dh   string // llave pública del navegador (65 bytes, base64url)
	Auth     string // secreto de autenticación (16 bytes, base64url)
}

// Message es el contenido que muestra el service worker (title, body, url).
type Message struct {
	Title string `json:"title"`
	Body  string `json:"body"`
	URL   string `json:"url,omitempty"`
	Tag   string `json:"tag,omitempty"`
}

// Sender firma y envía notificaciones.
type Sender struct {
	PublicKey string // base64url, 65 bytes sin comprimir
	priv      *ecdsa.PrivateKey
	subject   string
	client    *http.Client
}

// NewSender valida el par de llaves VAPID. subject es "mailto:..." o una URL https.
func NewSender(publicKey, privateKey, subject string) (*Sender, error) {
	d, err := b64.DecodeString(strings.TrimRight(privateKey, "="))
	if err != nil || len(d) != 32 {
		return nil, errors.New("VAPID_PRIVATE_KEY no es una llave P-256 en base64url")
	}
	priv, err := ecdsa.ParseRawPrivateKey(elliptic.P256(), d)
	if err != nil {
		return nil, fmt.Errorf("VAPID_PRIVATE_KEY inválida: %w", err)
	}
	pub, err := priv.PublicKey.Bytes()
	if err != nil {
		return nil, err
	}
	if b64.EncodeToString(pub) != strings.TrimRight(publicKey, "=") {
		return nil, errors.New("VAPID_PUBLIC_KEY no corresponde a VAPID_PRIVATE_KEY")
	}
	if !strings.HasPrefix(subject, "mailto:") && !strings.HasPrefix(subject, "https://") {
		return nil, errors.New("VAPID_SUBJECT debe empezar con mailto: o https://")
	}
	return &Sender{
		PublicKey: b64.EncodeToString(pub),
		priv:      priv,
		subject:   subject,
		client:    &http.Client{Timeout: 10 * time.Second},
	}, nil
}

// GenerateKeys crea un par de llaves VAPID nuevo (pública, privada) en base64url.
func GenerateKeys() (string, string, error) {
	k, err := ecdh.P256().GenerateKey(rand.Reader)
	if err != nil {
		return "", "", err
	}
	return b64.EncodeToString(k.PublicKey().Bytes()), b64.EncodeToString(k.Bytes()), nil
}

// hostsPermitidos: solo se envía a servicios push conocidos (evita que una suscripción
// falsa convierta a la API en un cliente HTTP hacia cualquier dirección).
var hostsPermitidos = []string{
	"fcm.googleapis.com",
	"updates.push.services.mozilla.com",
	".push.apple.com",
	".notify.windows.com",
}

// ValidEndpoint dice si el endpoint es https y de un servicio push conocido.
func ValidEndpoint(endpoint string) bool {
	u, err := url.Parse(endpoint)
	if err != nil || u.Scheme != "https" || u.Host == "" || u.User != nil || len(endpoint) > 1024 {
		return false
	}
	h := strings.ToLower(u.Hostname())
	for _, p := range hostsPermitidos {
		if h == p || (strings.HasPrefix(p, ".") && strings.HasSuffix(h, p)) {
			return true
		}
	}
	return false
}

// Send cifra el mensaje para la suscripción y lo entrega al servicio push.
func (s *Sender) Send(ctx context.Context, sub Subscription, msg Message) error {
	if !ValidEndpoint(sub.Endpoint) {
		return errors.New("endpoint de push no permitido")
	}
	payload, err := json.Marshal(msg)
	if err != nil {
		return err
	}
	body, err := Encrypt(sub, payload)
	if err != nil {
		return err
	}
	auth, err := s.vapidHeader(sub.Endpoint)
	if err != nil {
		return err
	}
	req, err := http.NewRequestWithContext(ctx, http.MethodPost, sub.Endpoint, bytes.NewReader(body))
	if err != nil {
		return err
	}
	req.Header.Set("Authorization", auth)
	req.Header.Set("Content-Encoding", "aes128gcm")
	req.Header.Set("Content-Type", "application/octet-stream")
	req.Header.Set("TTL", "86400")
	req.Header.Set("Urgency", "normal")
	res, err := s.client.Do(req)
	if err != nil {
		return err
	}
	defer res.Body.Close()
	_, _ = io.Copy(io.Discard, io.LimitReader(res.Body, 4096))
	switch {
	case res.StatusCode == http.StatusNotFound || res.StatusCode == http.StatusGone:
		return ErrGone
	case res.StatusCode >= 300:
		return fmt.Errorf("servicio push respondió %d", res.StatusCode)
	}
	return nil
}

// vapidHeader arma "vapid t=<jwt>, k=<llave pública>" (RFC 8292).
func (s *Sender) vapidHeader(endpoint string) (string, error) {
	u, err := url.Parse(endpoint)
	if err != nil {
		return "", err
	}
	header := b64.EncodeToString([]byte(`{"typ":"JWT","alg":"ES256"}`))
	claims, _ := json.Marshal(map[string]any{
		"aud": u.Scheme + "://" + u.Host,
		"exp": time.Now().Add(12 * time.Hour).Unix(),
		"sub": s.subject,
	})
	unsigned := header + "." + b64.EncodeToString(claims)
	h := sha256.Sum256([]byte(unsigned))
	r, sig, err := ecdsa.Sign(rand.Reader, s.priv, h[:])
	if err != nil {
		return "", err
	}
	raw := make([]byte, 64)
	r.FillBytes(raw[:32])
	sig.FillBytes(raw[32:])
	return "vapid t=" + unsigned + "." + b64.EncodeToString(raw) + ", k=" + s.PublicKey, nil
}

func hmacSHA256(key, data []byte) []byte {
	m := hmac.New(sha256.New, key)
	m.Write(data)
	return m.Sum(nil)
}

// hkdfExpand de un solo bloque (longitud ≤ 32), suficiente para RFC 8291.
func hkdfExpand(prk, info []byte, n int) []byte {
	return hmacSHA256(prk, append(append([]byte{}, info...), 0x01))[:n]
}

// Encrypt cifra el payload para el navegador (RFC 8291) en un solo registro aes128gcm.
func Encrypt(sub Subscription, payload []byte) ([]byte, error) {
	uaPub, err := b64.DecodeString(strings.TrimRight(sub.P256dh, "="))
	if err != nil || len(uaPub) != 65 {
		return nil, errors.New("p256dh inválida")
	}
	authSecret, err := b64.DecodeString(strings.TrimRight(sub.Auth, "="))
	if err != nil || len(authSecret) != 16 {
		return nil, errors.New("auth inválida")
	}
	if len(payload) > 3800 {
		return nil, errors.New("mensaje demasiado largo")
	}
	uaKey, err := ecdh.P256().NewPublicKey(uaPub)
	if err != nil {
		return nil, errors.New("p256dh no es un punto P-256")
	}
	asPriv, err := ecdh.P256().GenerateKey(rand.Reader)
	if err != nil {
		return nil, err
	}
	asPub := asPriv.PublicKey().Bytes()
	shared, err := asPriv.ECDH(uaKey)
	if err != nil {
		return nil, err
	}
	salt := make([]byte, 16)
	if _, err := rand.Read(salt); err != nil {
		return nil, err
	}

	// IKM = HKDF(auth_secret, ecdh_secret, "WebPush: info" || 0 || ua_public || as_public, 32)
	prkKey := hmacSHA256(authSecret, shared)
	keyInfo := append(append([]byte("WebPush: info\x00"), uaPub...), asPub...)
	ikm := hkdfExpand(prkKey, keyInfo, 32)
	// CEK y NONCE (RFC 8188)
	prk := hmacSHA256(salt, ikm)
	cek := hkdfExpand(prk, []byte("Content-Encoding: aes128gcm\x00"), 16)
	nonce := hkdfExpand(prk, []byte("Content-Encoding: nonce\x00"), 12)

	block, err := aes.NewCipher(cek)
	if err != nil {
		return nil, err
	}
	gcm, err := cipher.NewGCM(block)
	if err != nil {
		return nil, err
	}
	// Un solo registro: payload || 0x02 (delimitador de último registro, sin relleno).
	plain := append(append([]byte{}, payload...), 0x02)
	cipherText := gcm.Seal(nil, nonce, plain, nil)

	var out bytes.Buffer
	out.Write(salt)
	_ = binary.Write(&out, binary.BigEndian, uint32(4096))
	out.WriteByte(byte(len(asPub)))
	out.Write(asPub)
	out.Write(cipherText)
	return out.Bytes(), nil
}
