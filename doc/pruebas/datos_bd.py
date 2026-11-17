"""Capturas de los datos de práctica en PostgreSQL. Uso: python datos_bd.py <dir_wizard> <tenant_id> <db_user> <db_name>"""
import sys, subprocess, pathlib
from playwright.sync_api import sync_playwright

W, T, U, DB = pathlib.Path(sys.argv[1]), sys.argv[2], sys.argv[3], sys.argv[4]
Q = {
    "bd_01_ventas": ("Ventas del negocio (tabla sales + sale_payments)", f"""
        SELECT s.ticket_number AS ticket, s.total, s.origin AS origen, s.status AS estado,
               (SELECT string_agg(p.method, ', ') FROM sale_payments p WHERE p.sale_id = s.id) AS pago,
               to_char(s.created_at AT TIME ZONE 'America/Mexico_City', 'DD/MM HH24:MI') AS hora
        FROM sales s WHERE s.tenant_id = '{T}' ORDER BY s.ticket_number"""),
    "bd_02_citas": ("Citas (tabla appointments)", f"""
        SELECT to_char(scheduled_start AT TIME ZONE 'America/Mexico_City', 'DD/MM HH24:MI') AS inicio,
               status AS estado, notes AS nota
        FROM appointments WHERE tenant_id = '{T}' ORDER BY scheduled_start"""),
    "bd_03_inventario": ("Existencias y movimientos (tablas inventory e inventory_movements)", f"""
        SELECT i.name AS producto, inv.quantity AS existencia, inv.min_stock AS minimo,
               (SELECT count(*) FROM inventory_movements m WHERE m.item_id = i.id) AS movimientos
        FROM inventory inv JOIN items i ON i.id = inv.item_id WHERE inv.tenant_id = '{T}'"""),
    "bd_04_sincronizacion": ("Eventos enviados por el teléfono (tabla sync_events)", f"""
        SELECT event_type AS tipo, status AS estado, COALESCE(reject_reason, '') AS motivo,
               to_char(client_time AT TIME ZONE 'America/Mexico_City', 'HH24:MI:SS') AS hora_en_telefono,
               to_char(received_at AT TIME ZONE 'America/Mexico_City', 'HH24:MI:SS') AS hora_recibido
        FROM sync_events WHERE tenant_id = '{T}' ORDER BY received_at"""),
    "bd_05_auditoria": ("Bitácora de auditoría (tabla audit_logs, últimos 15)", f"""
        SELECT to_char(occurred_at AT TIME ZONE 'America/Mexico_City', 'HH24:MI:SS') AS hora,
               actor_type AS actor, action AS accion, severity AS severidad
        FROM audit_logs WHERE tenant_id = '{T}' ORDER BY occurred_at DESC LIMIT 15"""),
    "bd_06_compra_y_dispositivo": ("Compra del plan y teléfono activado (billing_orders, devices)", f"""
        SELECT 'pedido' AS registro, status AS estado, scale_tier || ' · ' || billing_period AS detalle,
               to_char(amount_cents / 100.0, 'FM$999,990.00') AS monto
        FROM billing_orders WHERE tenant_id = '{T}'
        UNION ALL
        SELECT 'teléfono', status, name, '' FROM devices WHERE tenant_id = '{T}'"""),
}
CSS = """body{font-family:'Segoe UI',Arial,sans-serif;margin:24px;color:#0f172a;background:#fff}
h2{font-size:18px;margin:0 0 4px}p{color:#64748b;margin:0 0 14px;font-size:13px}
table{border-collapse:collapse;font-size:13px;width:100%}th{background:#0f172a;color:#fff;text-align:left;padding:7px 10px}
td{border-bottom:1px solid #e2e8f0;padding:6px 10px}tr:nth-child(even) td{background:#f8fafc}"""

with sync_playwright() as p:
    br = p.chromium.launch(channel="chrome", headless=True)
    pg = br.new_page(viewport={"width": 1100, "height": 400})
    for name, (title, sql) in Q.items():
        html = subprocess.run(["docker", "exec", "-i", "omniserv_postgres", "psql", "-U", U, "-d", DB, "-H", "-P", "footer=off", "-c", sql],
                              capture_output=True, text=True, encoding="utf-8", check=True).stdout
        doc = f"<html><head><meta charset='utf-8'><style>{CSS}</style></head><body><h2>{title}</h2><p>Barbería El Ensayo · datos de práctica · consulta en PostgreSQL</p>{html}</body></html>"
        pg.set_content(doc)
        pg.screenshot(path=str(W / f"{name}.png"), full_page=True)
        print("captura", name)
    br.close()
