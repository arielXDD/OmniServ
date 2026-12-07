package activation

import (
	"crypto/hmac"
	"crypto/rand"
	"crypto/sha256"
	"encoding/hex"
	"errors"
	"strings"
)

// Alfabeto sin caracteres ambiguos (sin I, L, O, 0, 1): 31 símbolos.
// 12 símbolos ≈ 59,4 bits de entropía (auditoría, sección 8.4).
const (
	alphabet   = "ABCDEFGHJKMNPQRSTUVWXYZ23456789"
	codeLen    = 12
	codePrefix = "OMNI"
)

var errCodeFormat = errors.New("formato de código inválido")

// generateCode devuelve un código nuevo con formato OMNI-XXXX-XXXX-XXXX.
// Usa muestreo con rechazo para que cada símbolo sea uniforme.
func generateCode() (string, error) {
	out := make([]byte, 0, codeLen)
	buf := make([]byte, 32)
	limit := byte(256 - 256%len(alphabet)) // 248: descarta bytes que sesgarían el módulo
	for len(out) < codeLen {
		if _, err := rand.Read(buf); err != nil {
			return "", err
		}
		for _, b := range buf {
			if b < limit && len(out) < codeLen {
				out = append(out, alphabet[int(b)%len(alphabet)])
			}
		}
	}
	return formatCode(string(out)), nil
}

func formatCode(body string) string {
	return codePrefix + "-" + body[0:4] + "-" + body[4:8] + "-" + body[8:12]
}

// normalizeCode acepta lo que escribe una persona ("omni 7kq4-xm2p 9rta") y
// devuelve los 12 símbolos canónicos, o error si no puede ser un código válido.
func normalizeCode(input string) (string, error) {
	s := strings.ToUpper(input)
	s = strings.NewReplacer("-", "", " ", "", "\t", "", "_", "").Replace(s)
	s = strings.TrimPrefix(s, codePrefix)
	if len(s) != codeLen {
		return "", errCodeFormat
	}
	for i := 0; i < len(s); i++ {
		if !strings.ContainsRune(alphabet, rune(s[i])) {
			return "", errCodeFormat
		}
	}
	return s, nil
}

// hashCode: HMAC-SHA256 con pepper (ACTIVATION_PEPPER). Con solo la base de datos
// no se pueden probar códigos por fuerza bruta sin conocer el pepper.
func hashCode(pepper []byte, body string) string {
	m := hmac.New(sha256.New, pepper)
	m.Write([]byte(body))
	return hex.EncodeToString(m.Sum(nil))
}

// CodeHash normaliza un código escrito por una persona y devuelve el HMAC con el que
// se busca en activation_codes (lo usa el punto de venta de escritorio, D.37).
func CodeHash(pepper, input string) (string, error) {
	body, err := normalizeCode(input)
	if err != nil {
		return "", err
	}
	return hashCode([]byte(pepper), body), nil
}

// IssueCode genera un código OMNI-XXXX-XXXX-XXXX y el HMAC que guarda
// activation_codes. El canje del teléfono usa el mismo pepper y el mismo hash.
func IssueCode(pepper string) (formatted, hash, hint string, err error) {
	formatted, err = generateCode()
	if err != nil {
		return "", "", "", err
	}
	body, err := normalizeCode(formatted)
	if err != nil {
		return "", "", "", err
	}
	return formatted, hashCode([]byte(pepper), body), body[8:], nil
}
