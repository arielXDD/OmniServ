package billing

import (
	"context"
	"io"
	"net"
	"net/http"
	"regexp"
	"strings"
	"sync"
	"time"
)

// Disponibilidad de dominios en tiempo real, sin llaves ni costo:
//   - RDAP (registro oficial, JSON por HTTPS) para .com, .net, .shop, .store y .online.
//   - WHOIS de NIC México (puerto 43) para .mx y .com.mx, que no tienen RDAP.
// "Disponible" significa que el registro no lo tiene; un dominio premium o reservado
// todavía puede rechazarse al comprarlo, por eso la web dice "parece disponible".

type TLDOffer struct {
	TLD        string
	PriceCents int // por año, ya con la administración incluida (MXN)
	rdap       string
	whois      string
}

// shortcut: bases RDAP fijas (salen de https://data.iana.org/rdap/dns.json, 2026-12);
// si un registro cambia de servidor, actualizar aquí o leer el bootstrap de IANA.
// Precios provisionales: ajustarlos al costo real del registrador elegido.
var tldOffers = []TLDOffer{
	{TLD: "com", PriceCents: 399_00, rdap: "https://rdap.verisign.com/com/v1/"},
	{TLD: "mx", PriceCents: 749_00, whois: "whois.mx:43"},
	{TLD: "com.mx", PriceCents: 449_00, whois: "whois.mx:43"},
	{TLD: "net", PriceCents: 449_00, rdap: "https://rdap.verisign.com/net/v1/"},
	{TLD: "shop", PriceCents: 299_00, rdap: "https://rdap.gmoregistry.net/rdap/"},
	{TLD: "store", PriceCents: 299_00, rdap: "https://rdap.radix.host/rdap/"},
	{TLD: "online", PriceCents: 299_00, rdap: "https://rdap.radix.host/rdap/"},
}

func offerFor(domain string) (TLDOffer, bool) {
	// El más largo primero: "x.com.mx" es .com.mx, no .mx.
	var best TLDOffer
	found := false
	for _, o := range tldOffers {
		if strings.HasSuffix(domain, "."+o.TLD) && len(o.TLD) > len(best.TLD) {
			best, found = o, true
		}
	}
	return best, found
}

type Availability struct {
	Domain     string `json:"dominio"`
	TLD        string `json:"tld"`
	Status     string `json:"estado"` // disponible | ocupado | desconocido
	PriceCents int    `json:"precio_cents"`
}

type cached struct {
	status string
	at     time.Time
}

type domainChecker struct {
	http  *http.Client
	dial  func(ctx context.Context, network, addr string) (net.Conn, error)
	mu    sync.Mutex
	cache map[string]cached
}

func newDomainChecker() *domainChecker {
	d := &net.Dialer{Timeout: 5 * time.Second}
	return &domainChecker{
		http:  &http.Client{Timeout: 6 * time.Second},
		dial:  d.DialContext,
		cache: map[string]cached{},
	}
}

const availabilityTTL = 10 * time.Minute

// Check consulta todas las terminaciones en paralelo para un nombre ya validado.
func (d *domainChecker) Check(ctx context.Context, label string) []Availability {
	out := make([]Availability, len(tldOffers))
	var wg sync.WaitGroup
	for i, o := range tldOffers {
		out[i] = Availability{Domain: label + "." + o.TLD, TLD: o.TLD, PriceCents: o.PriceCents}
		wg.Add(1)
		go func(i int, o TLDOffer) {
			defer wg.Done()
			out[i].Status = d.status(ctx, out[i].Domain, o)
		}(i, o)
	}
	wg.Wait()
	return out
}

func (d *domainChecker) status(ctx context.Context, domain string, o TLDOffer) string {
	d.mu.Lock()
	if c, ok := d.cache[domain]; ok && time.Since(c.at) < availabilityTTL {
		d.mu.Unlock()
		return c.status
	}
	d.mu.Unlock()

	var st string
	if o.rdap != "" {
		st = d.rdap(ctx, o.rdap, domain)
	} else {
		st = d.whois(ctx, o.whois, domain)
	}
	if st != "desconocido" {
		d.mu.Lock()
		if len(d.cache) > 5000 {
			d.cache = map[string]cached{}
		}
		d.cache[domain] = cached{status: st, at: time.Now()}
		d.mu.Unlock()
	}
	return st
}

func (d *domainChecker) rdap(ctx context.Context, base, domain string) string {
	req, err := http.NewRequestWithContext(ctx, http.MethodGet, base+"domain/"+domain, nil)
	if err != nil {
		return "desconocido"
	}
	req.Header.Set("Accept", "application/rdap+json")
	res, err := d.http.Do(req)
	if err != nil {
		return "desconocido"
	}
	defer res.Body.Close()
	_, _ = io.Copy(io.Discard, io.LimitReader(res.Body, 64<<10))
	switch res.StatusCode {
	case http.StatusOK:
		return "ocupado"
	case http.StatusNotFound:
		return "disponible"
	}
	return "desconocido"
}

func (d *domainChecker) whois(ctx context.Context, server, domain string) string {
	conn, err := d.dial(ctx, "tcp", server)
	if err != nil {
		return "desconocido"
	}
	defer conn.Close()
	_ = conn.SetDeadline(time.Now().Add(6 * time.Second))
	if _, err := io.WriteString(conn, domain+"\r\n"); err != nil {
		return "desconocido"
	}
	b, _ := io.ReadAll(io.LimitReader(conn, 32<<10))
	return whoisStatus(string(b), domain)
}

func whoisStatus(resp, domain string) string {
	switch {
	case strings.Contains(resp, "Object_Not_Found"):
		return "disponible"
	case strings.Contains(strings.ToLower(resp), "domain name:") && strings.Contains(strings.ToLower(resp), domain):
		return "ocupado"
	}
	return "desconocido"
}

var reLabel = regexp.MustCompile(`^[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?$`)

// cleanLabel convierte lo que escribe el cliente ("Tienda Lupita.com") en un nombre
// de dominio válido sin terminación ("tiendalupita"). Acentos y ñ se simplifican.
func cleanLabel(v string) (string, bool) {
	v = strings.ToLower(strings.TrimSpace(v))
	v = strings.TrimPrefix(strings.TrimPrefix(v, "https://"), "http://")
	v = strings.TrimPrefix(v, "www.")
	if i := strings.IndexByte(v, '.'); i >= 0 {
		v = v[:i]
	}
	var b strings.Builder
	for _, r := range v {
		switch r {
		case 'á', 'à', 'ä':
			r = 'a'
		case 'é', 'è', 'ë':
			r = 'e'
		case 'í', 'ì', 'ï':
			r = 'i'
		case 'ó', 'ò', 'ö':
			r = 'o'
		case 'ú', 'ù', 'ü':
			r = 'u'
		case 'ñ':
			r = 'n'
		case ' ', '_':
			continue
		}
		b.WriteRune(r)
	}
	out := b.String()
	return out, reLabel.MatchString(out)
}

var reTLD = regexp.MustCompile(`^[a-z]{2,24}$`)

// cleanHost valida un dominio completo que el cliente ya tiene ("mitienda.com.mx").
func cleanHost(v string) (string, bool) {
	v = strings.ToLower(strings.TrimSpace(v))
	v = strings.TrimPrefix(strings.TrimPrefix(v, "https://"), "http://")
	v = strings.TrimSuffix(strings.SplitN(v, "/", 2)[0], ".")
	v = strings.TrimPrefix(v, "www.")
	labels := strings.Split(v, ".")
	if len(v) > 253 || len(labels) < 2 || !reTLD.MatchString(labels[len(labels)-1]) {
		return "", false
	}
	for _, l := range labels {
		if !reLabel.MatchString(l) {
			return "", false
		}
	}
	return v, true
}
