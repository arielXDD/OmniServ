// Genera el par de llaves VAPID para las notificaciones push (PWA.7).
//
//	go run ./cmd/vapid
//
// Copia las dos líneas al .env de la API (o a los secretos del servidor). La privada
// nunca se sube al repositorio; si se cambia, las suscripciones existentes dejan de servir.
package main

import (
	"fmt"
	"os"

	"github.com/ariel/omniserv-api/internal/platform/webpush"
)

func main() {
	pub, priv, err := webpush.GenerateKeys()
	if err != nil {
		fmt.Fprintln(os.Stderr, "no se pudieron generar las llaves:", err)
		os.Exit(1)
	}
	fmt.Println("VAPID_PUBLIC_KEY=" + pub)
	fmt.Println("VAPID_PRIVATE_KEY=" + priv)
	fmt.Println("VAPID_SUBJECT=mailto:soporte@tudominio.com")
}
