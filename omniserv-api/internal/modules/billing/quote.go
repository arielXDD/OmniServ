package billing

import "math"

// Precios en centavos. Deben coincidir con omniserv-web/src/lib/offerings.ts:
// el navegador muestra la cotización y el servidor vuelve a calcular el cobro.

const (
	userExtraMonthlyCents   = 99_00
	branchExtraMonthlyCents = 199_00
	packageRate             = 0.10
	annualRate              = 0.15
	taxRate                 = 0.16
)

type scaleTier struct {
	id           string
	monthlyCents int
	users        int
	branches     int
	tenantPlan   string
}

var scaleTiers = map[string]scaleTier{
	"alacarta":    {id: "alacarta", monthlyCents: 0, users: 1, branches: 1, tenantPlan: "starter"},
	"emprendedor": {id: "emprendedor", monthlyCents: 249_00, users: 1, branches: 1, tenantPlan: "starter"},
	"estandar":    {id: "estandar", monthlyCents: 499_00, users: 2, branches: 1, tenantPlan: "pro"},
	"pro":         {id: "pro", monthlyCents: 899_00, users: 5, branches: 2, tenantPlan: "pro"},
	"empresa":     {id: "empresa", monthlyCents: 1499_00, users: 10, branches: 5, tenantPlan: "enterprise"},
}

var scaleTierNames = map[string]string{
	"alacarta": "A la carta", "emprendedor": "Emprendedor", "estandar": "Estándar", "pro": "Negocio Pro", "empresa": "Empresa",
}

// offeringCents es el precio mensual de cada servicio del cotizador.
var offeringCents = map[string]int{
	"caja": 349_00, "inventario": 299_00, "compras": 199_00, "agenda": 149_00,
	"clientes": 149_00, "reportes": 99_00, "sucursales": 249_00, "conteos": 199_00,
	"codigos": 149_00, "lotes": 199_00, "variantes": 149_00, "listas": 149_00,
	"traspasos": 149_00, "reorden": 99_00, "escaparate": 349_00, "recoger": 199_00,
	"apartar": 149_00, "cuenta": 99_00, "avisos": 99_00, "favoritos": 99_00,
	"devoluciones": 149_00, "donde": 149_00, "seguimiento": 99_00, "puntos": 149_00,
	"resenas": 99_00, "cotizar": 149_00, "factura": 99_00,
}

// ServiceMonthlyCents devuelve el precio mensual de un servicio del cotizador
// (sin IVA). ok es false si el servicio no existe.
func ServiceMonthlyCents(serviceID string) (cents int, ok bool) {
	cents, ok = offeringCents[serviceID]
	return cents, ok
}

var mostrador = []string{"caja", "inventario", "reportes"}

var verticalServices = map[string][]string{
	"mostrador":     append([]string{}, mostrador...),
	"ferreteria":    append(append([]string{}, mostrador...), "compras", "codigos", "escaparate", "recoger"),
	"refaccionaria": append(append([]string{}, mostrador...), "compras", "codigos", "escaparate", "recoger"),
	"abarrotes":     append(append([]string{}, mostrador...), "compras", "lotes", "conteos", "reorden"),
	"farmacia":      append(append([]string{}, mostrador...), "compras", "lotes", "conteos", "reorden"),
	"boutique":      append(append([]string{}, mostrador...), "variantes", "listas", "escaparate"),
	"taller":        append(append([]string{}, mostrador...), "agenda", "clientes", "compras", "codigos"),
}

// QuoteInput es lo que elige quien arma el plan. El monto no viene del cliente.
type QuoteInput struct {
	Billing    string
	ScaleTier  string
	Users      int
	Branches   int
	ServiceIDs []string
	VerticalID string
}

// Quote es el cobro que el servidor está dispuesto a enviar a Mercado Pago.
type Quote struct {
	Input       QuoteInput
	DueCents    int
	// MonthlyCents: el plan al mes, sin IVA ni descuento anual (lo que ve el negocio en la app, D.36).
	MonthlyCents int
	TenantPlan  string
	CoreModules []string
	// WebModules son funciones solo del negocio (sitio y tienda en línea): van a
	// tenants.modules pero no al código de activación de la app móvil.
	WebModules []string
	Template   string
}

func roundHalfUp(v float64) int {
	return int(math.Floor(v + 0.5))
}

// buildQuote recalcula el total con las mismas reglas que el cotizador web.
// ok es false si el nivel, un servicio o el periodo no existen, o si el total es 0.
func buildQuote(in QuoteInput) (Quote, bool) {
	tier, ok := scaleTiers[in.ScaleTier]
	if !ok {
		return Quote{}, false
	}
	if in.Billing != "monthly" && in.Billing != "annual" {
		return Quote{}, false
	}
	if in.Users < 1 || in.Users > 200 || in.Branches < 1 || in.Branches > 50 {
		return Quote{}, false
	}

	var packageSet map[string]struct{}
	template := "personalizado"
	if in.VerticalID != "" && in.VerticalID != "personalizado" {
		ids, found := verticalServices[in.VerticalID]
		if !found {
			return Quote{}, false
		}
		packageSet = make(map[string]struct{}, len(ids))
		for _, id := range ids {
			packageSet[id] = struct{}{}
		}
		template = in.VerticalID
	}

	seen := make(map[string]struct{}, len(in.ServiceIDs))
	var list, packageList int
	for _, id := range in.ServiceIDs {
		if _, dup := seen[id]; dup {
			continue
		}
		seen[id] = struct{}{}
		price, found := offeringCents[id]
		if !found {
			return Quote{}, false
		}
		list += price
		if _, inPkg := packageSet[id]; inPkg {
			packageList += price
		}
	}

	extraUsers := in.Users - tier.users
	if extraUsers < 0 {
		extraUsers = 0
	}
	extraBranches := in.Branches - tier.branches
	if extraBranches < 0 {
		extraBranches = 0
	}
	discount := roundHalfUp(float64(packageList) * packageRate)
	monthly := tier.monthlyCents + extraUsers*userExtraMonthlyCents + extraBranches*branchExtraMonthlyCents + list - discount
	if monthly < 0 {
		monthly = 0
	}

	var due int
	if in.Billing == "annual" {
		annual := monthly * 12
		after := roundHalfUp(float64(annual) * (1 - annualRate))
		due = after + roundHalfUp(float64(after)*taxRate)
	} else {
		due = monthly + roundHalfUp(float64(monthly)*taxRate)
	}
	if due <= 0 {
		return Quote{}, false
	}

	return Quote{
		Input:        in,
		DueCents:     due,
		MonthlyCents: monthly,
		TenantPlan:   tier.tenantPlan,
		CoreModules:  coreModules(seen),
		WebModules:   webModules(seen),
		Template:     template,
	}, true
}

// PlanQuote recalcula el plan contratado (lo usa "Más funciones" para mostrar lo que paga
// el negocio, D.36). ok es false si el plan guardado ya no cotiza.
func PlanQuote(in QuoteInput) (Quote, bool) { return buildQuote(in) }

// ScaleTierName es el nombre visible del nivel ("Estándar"); "" si no existe.
func ScaleTierName(id string) string { return scaleTierNames[id] }

// coreModules traduce los servicios del cotizador a los módulos que entiende
// la app (pos, agenda, crm, inventory). Siempre incluye pos.
func coreModules(selected map[string]struct{}) []string {
	has := map[string]bool{"pos": true}
	for id := range selected {
		switch id {
		case "agenda":
			has["agenda"] = true
		case "clientes":
			has["crm"] = true
		case "inventario", "compras", "sucursales", "conteos", "lotes", "traspasos", "reorden":
			has["inventory"] = true
		}
	}
	order := []string{"pos", "agenda", "crm", "inventory"}
	out := make([]string, 0, 4)
	for _, id := range order {
		if has[id] {
			out = append(out, id)
		}
	}
	return out
}

// webModules: el escaparate (sitio del negocio y tienda en línea, módulo "escaparate")
// se cobra en el plan y activa el editor del sitio en el POS (/site).
func webModules(selected map[string]struct{}) []string {
	if _, ok := selected["escaparate"]; ok {
		return []string{"escaparate"}
	}
	return nil
}
