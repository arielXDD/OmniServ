package sites

import (
	"encoding/json"
	"fmt"
	"regexp"
	"slices"
	"strings"
)

// Validación del JSON del editor de sitios (tema + bloques). Es la frontera de confianza:
// el sitio publicado lo ve cualquiera, así que solo se aceptan claves conocidas por forma,
// textos acotados y enlaces o imágenes con esquemas seguros (nada de javascript: ni data:).

const (
	maxBlocks    = 60
	maxListItems = 40
	maxText      = 4000
	maxItemText  = 2000
)

var (
	reKey      = regexp.MustCompile(`^[a-z]{1,20}$`)
	reBlockID  = regexp.MustCompile(`^[a-z0-9]{1,16}$`)
	reColor    = regexp.MustCompile(`^#[0-9a-fA-F]{6}$`)
	reFontID   = regexp.MustCompile(`^[a-z]{1,20}$`)
	reImage    = regexp.MustCompile(`^(/plantillas/fotos/[a-z0-9-]{1,40}\.webp|/api/v1/public/assets/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12})?$`)
	reLink     = regexp.MustCompile(`^(#[\w-]{0,40}|/[\w\-/?=&.]{0,200}|https?://[^\s"'<>]{1,300}|mailto:[^\s"'<>]{3,120}|tel:[\d+ ()-]{3,30})?$`)
	reVideo    = regexp.MustCompile(`^(https://(www\.)?(youtube\.com|youtu\.be|vimeo\.com)/[^\s"'<>]{1,200})?$`)
	blockTypes = map[string]bool{
		"hero": true, "text": true, "image": true, "gallery": true, "features": true, "menu": true, "cards": true, "stats": true,
		"cta": true, "visit": true, "faq": true, "form": true, "quote": true, "video": true, "spacer": true,
		"shop": true, "booking": true, "stock": true, "wholesale": true, "order": true,
	}
)

func oneOf(v string, opts ...string) bool { return slices.Contains(opts, v) }

type Theme struct {
	Name    string `json:"name"`
	Ink     string `json:"ink"`
	Paper   string `json:"paper"`
	Accent  string `json:"accent"`
	Heading string `json:"heading"`
	Body    string `json:"body"`
	Radius  int    `json:"radius"`
	Buttons string `json:"buttons"`
	Width   string `json:"width"`
}

type Style struct {
	Bg          string `json:"bg"`
	Align       string `json:"align"`
	Space       string `json:"space"`
	HidePhone   bool   `json:"hidePhone"`
	HideDesktop bool   `json:"hideDesktop"`
}

type Block struct {
	ID    string                     `json:"id"`
	Type  string                     `json:"type"`
	Style Style                      `json:"style"`
	Data  map[string]json.RawMessage `json:"data"`
}

type Page struct {
	Theme  Theme   `json:"theme"`
	Blocks []Block `json:"blocks"`
}

// ParsePage decodifica y valida una página; devuelve el JSON normalizado (sin campos desconocidos).
func ParsePage(raw []byte) (json.RawMessage, error) {
	var p Page
	dec := json.NewDecoder(strings.NewReader(string(raw)))
	dec.DisallowUnknownFields()
	if err := dec.Decode(&p); err != nil {
		return nil, fmt.Errorf("el sitio no tiene el formato del editor")
	}
	if err := p.validate(); err != nil {
		return nil, err
	}
	out, err := json.Marshal(p)
	if err != nil {
		return nil, err
	}
	return out, nil
}

func (p *Page) validate() error {
	t := p.Theme
	if len([]rune(t.Name)) > 60 {
		return fmt.Errorf("el nombre del sitio es muy largo")
	}
	if !reColor.MatchString(t.Ink) || !reColor.MatchString(t.Paper) || !reColor.MatchString(t.Accent) {
		return fmt.Errorf("los colores deben ser #rrggbb")
	}
	if !reFontID.MatchString(t.Heading) || !reFontID.MatchString(t.Body) {
		return fmt.Errorf("tipografía no válida")
	}
	if t.Radius < 0 || t.Radius > 24 || !oneOf(t.Buttons, "pill", "soft", "square") || !oneOf(t.Width, "narrow", "normal", "wide") {
		return fmt.Errorf("forma del sitio no válida")
	}
	if len(p.Blocks) > maxBlocks {
		return fmt.Errorf("el sitio tiene más de %d bloques", maxBlocks)
	}
	for i, b := range p.Blocks {
		if err := b.validate(); err != nil {
			return fmt.Errorf("bloque %d: %w", i+1, err)
		}
	}
	return nil
}

func (b *Block) validate() error {
	if !reBlockID.MatchString(b.ID) || !blockTypes[b.Type] {
		return fmt.Errorf("tipo o identificador no válido")
	}
	s := b.Style
	if !oneOf(s.Bg, "page", "soft", "ink", "accent") || !oneOf(s.Align, "left", "center") || !oneOf(s.Space, "s", "m", "l") {
		return fmt.Errorf("estilo no válido")
	}
	if len(b.Data) > 20 {
		return fmt.Errorf("demasiados campos")
	}
	for k, v := range b.Data {
		if !reKey.MatchString(k) {
			return fmt.Errorf("campo %q no válido", k)
		}
		var str string
		if err := json.Unmarshal(v, &str); err == nil {
			if err := checkValue(k, str, maxText); err != nil {
				return err
			}
			continue
		}
		var list []map[string]string
		if err := json.Unmarshal(v, &list); err != nil {
			return fmt.Errorf("campo %q: solo se aceptan textos o listas de textos", k)
		}
		if len(list) > maxListItems {
			return fmt.Errorf("campo %q: más de %d elementos", k, maxListItems)
		}
		for _, item := range list {
			if len(item) > 10 {
				return fmt.Errorf("campo %q: elemento con demasiados datos", k)
			}
			for ik, iv := range item {
				if !reKey.MatchString(ik) {
					return fmt.Errorf("campo %q no válido", ik)
				}
				if err := checkValue(ik, iv, maxItemText); err != nil {
					return err
				}
			}
		}
	}
	return nil
}

// checkValue limita longitud y, para enlaces, imágenes y video, exige esquemas seguros.
func checkValue(key, v string, max int) error {
	if len([]rune(v)) > max {
		return fmt.Errorf("campo %q demasiado largo", key)
	}
	switch key {
	case "image", "src":
		if !reImage.MatchString(v) {
			return fmt.Errorf("imagen no permitida: sube la imagen o elige una de la biblioteca")
		}
	case "link":
		if !reLink.MatchString(v) {
			return fmt.Errorf("enlace no permitido")
		}
	case "url":
		if !reVideo.MatchString(v) {
			return fmt.Errorf("el video debe ser de YouTube o Vimeo")
		}
	}
	return nil
}
