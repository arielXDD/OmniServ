package webpush

import (
	"context"
	"crypto/aes"
	"crypto/cipher"
	"crypto/ecdh"
	"crypto/ecdsa"
	"crypto/rand"
	"crypto/sha256"
	"encoding/json"
	"io"
	"math/big"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
)

// navegador simula el lado del navegador: tiene su par de llaves y su secreto auth.
type navegador struct {
	priv *ecdh.PrivateKey
	auth []byte
}

func nuevoNavegador(t *testing.T) navegador {
	t.Helper()
	k, err := ecdh.P256().GenerateKey(rand.Reader)
	if err != nil {
		t.Fatal(err)
	}
	a := make([]byte, 16)
	_, _ = rand.Read(a)
	return navegador{priv: k, auth: a}
}

func (n navegador) sub(endpoint string) Subscription {
	return Subscription{Endpoint: endpoint, P256dh: b64.EncodeToString(n.priv.PublicKey().Bytes()), Auth: b64.EncodeToString(n.auth)}
}

// descifrar implementa el lado receptor de RFC 8291 para comprobar Encrypt.
func (n navegador) descifrar(t *testing.T, body []byte) []byte {
	t.Helper()
	salt, idlen := body[:16], int(body[20])
	asPub := body[21 : 21+idlen]
	ct := body[21+idlen:]
	asKey, err := ecdh.P256().NewPublicKey(asPub)
	if err != nil {
		t.Fatal(err)
	}
	shared, err := n.priv.ECDH(asKey)
	if err != nil {
		t.Fatal(err)
	}
	uaPub := n.priv.PublicKey().Bytes()
	ikm := hkdfExpand(hmacSHA256(n.auth, shared), append(append([]byte("WebPush: info\x00"), uaPub...), asPub...), 32)
	prk := hmacSHA256(salt, ikm)
	block, _ := aes.NewCipher(hkdfExpand(prk, []byte("Content-Encoding: aes128gcm\x00"), 16))
	gcm, _ := cipher.NewGCM(block)
	plain, err := gcm.Open(nil, hkdfExpand(prk, []byte("Content-Encoding: nonce\x00"), 12), ct, nil)
	if err != nil {
		t.Fatalf("no se pudo descifrar: %v", err)
	}
	if plain[len(plain)-1] != 0x02 {
		t.Fatal("falta el delimitador de último registro")
	}
	return plain[:len(plain)-1]
}

func TestEncryptSeDescifraEnElNavegador(t *testing.T) {
	n := nuevoNavegador(t)
	msg := []byte(`{"title":"OmniServ","body":"Nueva solicitud en tu sitio"}`)
	body, err := Encrypt(n.sub("https://fcm.googleapis.com/fcm/send/x"), msg)
	if err != nil {
		t.Fatal(err)
	}
	if got := n.descifrar(t, body); string(got) != string(msg) {
		t.Fatalf("descifrado = %q, se esperaba %q", got, msg)
	}
	// Dos envíos del mismo mensaje no se parecen (sal y llave efímera nuevas).
	otro, _ := Encrypt(n.sub("https://fcm.googleapis.com/fcm/send/x"), msg)
	if string(otro) == string(body) {
		t.Fatal("el cifrado debe ser distinto en cada envío")
	}
}

func TestEncryptRechazaLlavesInvalidas(t *testing.T) {
	if _, err := Encrypt(Subscription{P256dh: "abc", Auth: "abc"}, []byte("x")); err == nil {
		t.Fatal("se esperaba error con llaves inválidas")
	}
}

func TestValidEndpoint(t *testing.T) {
	casos := map[string]bool{
		"https://fcm.googleapis.com/fcm/send/abc":                     true,
		"https://updates.push.services.mozilla.com/wpush/v2/abc":      true,
		"https://web.push.apple.com/QGx":                              true,
		"https://wns2-bn3p.notify.windows.com/w/?token=abc":           true,
		"http://fcm.googleapis.com/fcm/send/abc":                      false,
		"https://169.254.169.254/latest/meta-data":                    false,
		"https://fcm.googleapis.com.evil.com/x":                       false,
		"https://user:pass@fcm.googleapis.com/x":                      false,
		"https://localhost:8080/api/v1/auth/login":                    false,
	}
	for u, want := range casos {
		if got := ValidEndpoint(u); got != want {
			t.Errorf("ValidEndpoint(%q) = %v, se esperaba %v", u, got, want)
		}
	}
}

func TestNewSenderValidaElPar(t *testing.T) {
	pub, priv, err := GenerateKeys()
	if err != nil {
		t.Fatal(err)
	}
	if _, err := NewSender(pub, priv, "mailto:soporte@ejemplo.com"); err != nil {
		t.Fatalf("par válido rechazado: %v", err)
	}
	otraPub, _, _ := GenerateKeys()
	if _, err := NewSender(otraPub, priv, "mailto:soporte@ejemplo.com"); err == nil {
		t.Fatal("se esperaba error con llaves que no corresponden")
	}
	if _, err := NewSender(pub, priv, "soporte@ejemplo.com"); err == nil {
		t.Fatal("se esperaba error con subject sin mailto:")
	}
}

func TestVapidFirmaVerificable(t *testing.T) {
	pub, priv, _ := GenerateKeys()
	s, _ := NewSender(pub, priv, "mailto:soporte@ejemplo.com")
	h, err := s.vapidHeader("https://fcm.googleapis.com/fcm/send/abc")
	if err != nil {
		t.Fatal(err)
	}
	if !strings.HasPrefix(h, "vapid t=") || !strings.HasSuffix(h, ", k="+pub) {
		t.Fatalf("cabecera inesperada: %s", h)
	}
	jwt := strings.TrimSuffix(strings.TrimPrefix(h, "vapid t="), ", k="+pub)
	partes := strings.Split(jwt, ".")
	var claims map[string]any
	raw, _ := b64.DecodeString(partes[1])
	_ = json.Unmarshal(raw, &claims)
	if claims["aud"] != "https://fcm.googleapis.com" {
		t.Fatalf("aud = %v", claims["aud"])
	}
	sig, _ := b64.DecodeString(partes[2])
	sum := sha256.Sum256([]byte(partes[0] + "." + partes[1]))
	r, ss := new(big.Int).SetBytes(sig[:32]), new(big.Int).SetBytes(sig[32:])
	if !ecdsa.Verify(&s.priv.PublicKey, sum[:], r, ss) {
		t.Fatal("la firma VAPID no se verifica con la llave pública")
	}
}

func TestSendEntregaYDetectaSuscripcionVencida(t *testing.T) {
	n := nuevoNavegador(t)
	pub, priv, _ := GenerateKeys()
	s, _ := NewSender(pub, priv, "mailto:soporte@ejemplo.com")

	var recibido []byte
	var cabeceras http.Header
	estado := http.StatusCreated
	srv := httptest.NewTLSServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		cabeceras = r.Header.Clone()
		recibido, _ = io.ReadAll(r.Body)
		w.WriteHeader(estado)
	}))
	defer srv.Close()
	s.client = srv.Client()
	// El servidor de prueba no es un servicio push conocido: se permite solo en esta prueba.
	hostsPermitidos = append(hostsPermitidos, "127.0.0.1")
	defer func() { hostsPermitidos = hostsPermitidos[:len(hostsPermitidos)-1] }()

	msg := Message{Title: "OmniServ", Body: "Prueba", URL: "/"}
	if err := s.Send(context.Background(), n.sub(srv.URL+"/push/abc"), msg); err != nil {
		t.Fatalf("Send: %v", err)
	}
	if cabeceras.Get("Content-Encoding") != "aes128gcm" || !strings.HasPrefix(cabeceras.Get("Authorization"), "vapid t=") {
		t.Fatalf("cabeceras incorrectas: %v", cabeceras)
	}
	var got Message
	if err := json.Unmarshal(n.descifrar(t, recibido), &got); err != nil || got != msg {
		t.Fatalf("mensaje recibido = %+v (%v)", got, err)
	}

	estado = http.StatusGone
	if err := s.Send(context.Background(), n.sub(srv.URL+"/push/abc"), msg); err != ErrGone {
		t.Fatalf("se esperaba ErrGone, llegó %v", err)
	}
}
