# ─── Build Stage ─────────────────────────────────────────────────────────────
FROM golang:1.26.10-alpine AS builder

WORKDIR /app

# Instalar certificados SSL y dependencias de compilación
RUN apk add --no-cache ca-certificates git tzdata

COPY go.mod go.sum ./
RUN go mod download

COPY . .

# Compilar binario estático optimizado sin símbolos de depuración
RUN CGO_ENABLED=0 GOOS=linux GOARCH=amd64 go build \
    -ldflags="-w -s" \
    -o /app/omniserv-api ./cmd/api

# ─── Distroless Runtime Stage ─────────────────────────────────────────────────
FROM gcr.io/distroless/static-debian12:nonroot

WORKDIR /app

# Copiar certificados y zonas horarias
COPY --from=builder /etc/ssl/certs/ca-certificates.crt /etc/ssl/certs/
COPY --from=builder /usr/share/zoneinfo /usr/share/zoneinfo

# Copiar binario y assets mínimos requeridos
COPY --from=builder /app/omniserv-api /app/omniserv-api

# Ejecutar como usuario no privilegiado (UID 65532 de distroless)
USER nonroot:nonroot

EXPOSE 8080

ENTRYPOINT ["/app/omniserv-api"]
