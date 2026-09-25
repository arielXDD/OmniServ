package sync

import "testing"

func TestAuthorizeDeviceEvent(t *testing.T) {
	staff := map[string]string{"cajera": "cajero", "agenda": "solo_agenda", "dueno": "owner"}
	cases := []struct {
		name, typ, actor string
		mods             []string
		ok               bool
	}{
		{"venta de cajera con pos", "sale.create", "cajera", []string{"pos"}, true},
		{"venta sin módulo pos", "sale.create", "cajera", []string{"inventory", "agenda"}, false},
		{"venta de rol solo_agenda", "sale.create", "agenda", []string{"pos"}, false},
		{"empleado desconocido o sin PIN", "sale.create", "otro", []string{"pos"}, false},
		{"actor vacío", "sale.create", "", []string{"pos"}, false},
		{"tipo desconocido", "tenant.update", "dueno", []string{"pos"}, false},
		{"cliente con crm", "customer.upsert", "dueno", []string{"crm"}, true},
		{"turno del owner", "shift.open", "dueno", []string{"pos"}, true},
	}
	for _, tc := range cases {
		reason := authorizeDeviceEvent(SyncEvent{EventType: tc.typ, ActorID: tc.actor}, tc.mods, staff)
		if (reason == "") != tc.ok {
			t.Errorf("%s: ok=%v, motivo=%q", tc.name, tc.ok, reason)
		}
	}
}
