// keygen.go — genera el par de claves RSA para JWT
// Uso: go run keygen.go
package main

import (
	"crypto/rand"
	"crypto/rsa"
	"crypto/x509"
	"encoding/pem"
	"fmt"
	"os"
)

func main() {
	if err := os.MkdirAll("keys", 0700); err != nil {
		panic(err)
	}

	fmt.Println("Generando clave RSA 2048 bits...")
	privateKey, err := rsa.GenerateKey(rand.Reader, 2048)
	if err != nil {
		panic(err)
	}

	// Guardar clave privada
	privFile, _ := os.OpenFile("keys/private.pem", os.O_CREATE|os.O_WRONLY|os.O_TRUNC, 0600)
	defer privFile.Close()
	pem.Encode(privFile, &pem.Block{
		Type:  "RSA PRIVATE KEY",
		Bytes: x509.MarshalPKCS1PrivateKey(privateKey),
	})

	// Guardar clave pública
	pubKeyBytes, _ := x509.MarshalPKIXPublicKey(&privateKey.PublicKey)
	pubFile, _ := os.OpenFile("keys/public.pem", os.O_CREATE|os.O_WRONLY|os.O_TRUNC, 0644)
	defer pubFile.Close()
	pem.Encode(pubFile, &pem.Block{
		Type:  "PUBLIC KEY",
		Bytes: pubKeyBytes,
	})

	fmt.Println("✅ Claves generadas:")
	fmt.Println("   keys/private.pem  (mantener SECRETO, nunca al repo)")
	fmt.Println("   keys/public.pem   (puede ser pública)")
}
