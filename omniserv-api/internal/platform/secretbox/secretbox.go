// Package secretbox cifra secretos pequeños (p. ej. el secreto TOTP del MFA) con
// AES-256-GCM antes de guardarlos en la base de datos (hallazgo H3).
//
// Formato guardado: "v1:" + base64url(nonce || ciphertext+tag).
// Los valores sin prefijo se consideran texto plano heredado: Open los devuelve
// tal cual para poder migrarlos (se vuelven a cifrar la próxima vez que se escriben).
package secretbox

import (
	"crypto/aes"
	"crypto/cipher"
	"crypto/rand"
	"crypto/sha256"
	"encoding/base64"
	"errors"
	"strings"
)

const prefix = "v1:"

// Box cifra y descifra con una clave derivada de APP_ENCRYPT_KEY.
type Box struct {
	aead cipher.AEAD
}

// New deriva una clave AES-256 (SHA-256) del secreto de la aplicación.
func New(secret string) (*Box, error) {
	if secret == "" {
		return nil, errors.New("secretbox: clave vacía")
	}
	key := sha256.Sum256([]byte("omniserv/secretbox/v1:" + secret))
	block, err := aes.NewCipher(key[:])
	if err != nil {
		return nil, err
	}
	aead, err := cipher.NewGCM(block)
	if err != nil {
		return nil, err
	}
	return &Box{aead: aead}, nil
}

// Seal cifra plaintext. `context` (p. ej. el id del usuario) se autentica pero no
// se cifra: un secreto copiado a otra fila no se puede descifrar.
func (b *Box) Seal(plaintext, context string) (string, error) {
	nonce := make([]byte, b.aead.NonceSize())
	if _, err := rand.Read(nonce); err != nil {
		return "", err
	}
	ct := b.aead.Seal(nil, nonce, []byte(plaintext), []byte(context))
	return prefix + base64.RawURLEncoding.EncodeToString(append(nonce, ct...)), nil
}

// Open descifra un valor producido por Seal con el mismo contexto.
// Si el valor no tiene el prefijo "v1:" (texto plano heredado), lo devuelve igual
// y legacy=true para que el llamador lo vuelva a guardar cifrado.
func (b *Box) Open(stored, context string) (plaintext string, legacy bool, err error) {
	if !strings.HasPrefix(stored, prefix) {
		return stored, stored != "", nil
	}
	raw, err := base64.RawURLEncoding.DecodeString(strings.TrimPrefix(stored, prefix))
	if err != nil {
		return "", false, errors.New("secretbox: formato inválido")
	}
	ns := b.aead.NonceSize()
	if len(raw) < ns {
		return "", false, errors.New("secretbox: valor truncado")
	}
	pt, err := b.aead.Open(nil, raw[:ns], raw[ns:], []byte(context))
	if err != nil {
		return "", false, errors.New("secretbox: no se pudo descifrar")
	}
	return string(pt), false, nil
}
