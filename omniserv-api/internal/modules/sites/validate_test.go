package sites

import (
	"strings"
	"testing"
)

const theme = `"theme":{"name":"Miga","ink":"#1e1a15","paper":"#f3eee5","accent":"#8c3a1c","heading":"fraunces","body":"intertight","radius":4,"buttons":"pill","width":"normal"}`
const style = `"style":{"bg":"page","align":"left","space":"m","hidePhone":false,"hideDesktop":false}`

func page(blocks string) []byte { return []byte(`{` + theme + `,"blocks":[` + blocks + `]}`) }

func TestParsePage(t *testing.T) {
	cases := []struct {
		name string
		in   []byte
		ok   bool
	}{
		{"sitio válido", page(`{"id":"a1","type":"hero",` + style + `,"data":{"title":"Pan","link":"#contacto","image":"/plantillas/fotos/pan-horno.webp"}}`), true},
		{"lista válida", page(`{"id":"a2","type":"menu",` + style + `,"data":{"items":[{"name":"Hogaza","price":"$95"}]}}`), true},
		{"imagen subida", page(`{"id":"a3","type":"image",` + style + `,"data":{"src":"/api/v1/public/assets/0f8fad5b-d9cb-469f-a165-70867728950e"}}`), true},
		{"enlace javascript", page(`{"id":"b1","type":"cta",` + style + `,"data":{"link":"javascript:alert(1)"}}`), false},
		{"imagen data:", page(`{"id":"b2","type":"image",` + style + `,"data":{"src":"data:image/png;base64,AAAA"}}`), false},
		{"imagen externa", page(`{"id":"b3","type":"image",` + style + `,"data":{"src":"https://evil.example/x.png"}}`), false},
		{"imagen en lista", page(`{"id":"b4","type":"gallery",` + style + `,"data":{"items":[{"src":"javascript:x"}]}}`), false},
		{"video ajeno", page(`{"id":"b5","type":"video",` + style + `,"data":{"url":"https://evil.example/v"}}`), false},
		{"tipo desconocido", page(`{"id":"b6","type":"script",` + style + `,"data":{}}`), false},
		{"campo desconocido", []byte(`{` + theme + `,"blocks":[],"html":"<script>"}`), false},
		{"color inválido", []byte(`{"theme":{"name":"x","ink":"red","paper":"#ffffff","accent":"#000000","heading":"a","body":"b","radius":4,"buttons":"pill","width":"normal"},"blocks":[]}`), false},
		{"texto enorme", page(`{"id":"b7","type":"text",` + style + `,"data":{"body":"` + strings.Repeat("a", maxText+1) + `"}}`), false},
		{"estilo inválido", page(`{"id":"b8","type":"text","style":{"bg":"url(x)","align":"left","space":"m"},"data":{}}`), false},
	}
	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			_, err := ParsePage(tc.in)
			if (err == nil) != tc.ok {
				t.Fatalf("esperaba ok=%v, error=%v", tc.ok, err)
			}
		})
	}
}
