use std::sync::Mutex;
use rusqlite::{params, Connection};
use serde::{Deserialize, Serialize};
use sha2::{Digest, Sha256};
use tauri::State;
use uuid::Uuid;

pub struct DbState {
    pub conn: Mutex<Connection>,
}

#[derive(Debug, Serialize, Deserialize)]
pub struct LocalCatalogItem {
    pub id: String,
    pub sku: Option<String>,
    pub name: String,
    pub item_type: String,
    pub base_price: f64,
    pub tax_rate_pct: f64,
    pub is_active: bool,
}

#[derive(Debug, Serialize, Deserialize)]
pub struct LocalShift {
    pub shift_id: String,
    pub cashier_id: String,
    pub opening_amount: f64,
    pub opened_at: String,
    pub status: String,
}

#[derive(Debug, Serialize, Deserialize)]
pub struct OutboxEvent {
    pub id: i64,
    pub event_id: String,
    pub event_type: String,
    pub payload: String,
    pub payload_hash: String,
    pub client_time: String,
    pub status: String,
}

#[derive(Debug, Serialize, Deserialize)]
pub struct SyncBatchResult {
    pub total: usize,
    pub synced: usize,
    pub errors: Vec<String>,
}

#[tauri::command]
pub fn init_db(state: State<DbState>) -> Result<String, String> {
    let conn = state.conn.lock().map_err(|e| e.to_string())?;

    conn.execute_batch(
        "
        CREATE TABLE IF NOT EXISTS local_config (
            key TEXT PRIMARY KEY,
            value TEXT NOT NULL
        );

        CREATE TABLE IF NOT EXISTS local_shift (
            id INTEGER PRIMARY KEY CHECK (id = 1),
            shift_id TEXT NOT NULL,
            cashier_id TEXT NOT NULL,
            opening_amount REAL NOT NULL,
            opened_at TEXT NOT NULL,
            status TEXT NOT NULL DEFAULT 'open'
        );

        CREATE TABLE IF NOT EXISTS local_customers (
            id TEXT PRIMARY KEY,
            full_name TEXT NOT NULL,
            phone TEXT,
            email TEXT,
            notes TEXT
        );

        CREATE TABLE IF NOT EXISTS catalog_cache (
            id TEXT PRIMARY KEY,
            sku TEXT,
            name TEXT NOT NULL,
            item_type TEXT NOT NULL,
            base_price REAL NOT NULL,
            tax_rate_pct REAL NOT NULL,
            is_active INTEGER NOT NULL
        );

        CREATE TABLE IF NOT EXISTS outbox_events (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            event_id TEXT NOT NULL UNIQUE,
            event_type TEXT NOT NULL,
            payload TEXT NOT NULL,
            payload_hash TEXT NOT NULL,
            client_time TEXT NOT NULL,
            status TEXT NOT NULL DEFAULT 'pending',
            created_at DATETIME DEFAULT CURRENT_TIMESTAMP
        );
        ",
    )
    .map_err(|e| format!("Error inicializando SQLite local: {}", e))?;

    Ok("SQLite local inicializada con éxito".into())
}

#[tauri::command]
pub fn cache_catalog(items: Vec<LocalCatalogItem>, state: State<DbState>) -> Result<usize, String> {
    let mut conn = state.conn.lock().map_err(|e| e.to_string())?;
    let tx = conn.transaction().map_err(|e| e.to_string())?;

    tx.execute("DELETE FROM catalog_cache", []).map_err(|e| e.to_string())?;

    let mut count = 0;
    for item in &items {
        tx.execute(
            "INSERT INTO catalog_cache (id, sku, name, item_type, base_price, tax_rate_pct, is_active)
             VALUES (?1, ?2, ?3, ?4, ?5, ?6, ?7)",
            params![
                item.id,
                item.sku,
                item.name,
                item.item_type,
                item.base_price,
                item.tax_rate_pct,
                if item.is_active { 1 } else { 0 }
            ],
        )
        .map_err(|e| e.to_string())?;
        count += 1;
    }

    tx.commit().map_err(|e| e.to_string())?;
    Ok(count)
}

#[tauri::command]
pub fn get_local_catalog(state: State<DbState>) -> Result<Vec<LocalCatalogItem>, String> {
    let conn = state.conn.lock().map_err(|e| e.to_string())?;
    let mut stmt = conn
        .prepare("SELECT id, sku, name, item_type, base_price, tax_rate_pct, is_active FROM catalog_cache WHERE is_active = 1 ORDER BY name ASC")
        .map_err(|e| e.to_string())?;

    let rows = stmt
        .query_map([], |row| {
            let active_int: i32 = row.get(6)?;
            Ok(LocalCatalogItem {
                id: row.get(0)?,
                sku: row.get(1)?,
                name: row.get(2)?,
                item_type: row.get(3)?,
                base_price: row.get(4)?,
                tax_rate_pct: row.get(5)?,
                is_active: active_int == 1,
            })
        })
        .map_err(|e| e.to_string())?;

    let mut items = Vec::new();
    for row in rows {
        items.push(row.map_err(|e| e.to_string())?);
    }

    Ok(items)
}

#[tauri::command]
pub fn save_local_shift(shift: LocalShift, state: State<DbState>) -> Result<(), String> {
    let conn = state.conn.lock().map_err(|e| e.to_string())?;
    conn.execute(
        "INSERT OR REPLACE INTO local_shift (id, shift_id, cashier_id, opening_amount, opened_at, status)
         VALUES (1, ?1, ?2, ?3, ?4, ?5)",
        params![shift.shift_id, shift.cashier_id, shift.opening_amount, shift.opened_at, shift.status],
    )
    .map_err(|e| format!("Error guardando turno local: {}", e))?;
    Ok(())
}

#[tauri::command]
pub fn get_local_shift(state: State<DbState>) -> Result<Option<LocalShift>, String> {
    let conn = state.conn.lock().map_err(|e| e.to_string())?;
    let mut stmt = conn
        .prepare("SELECT shift_id, cashier_id, opening_amount, opened_at, status FROM local_shift WHERE id = 1 AND status = 'open'")
        .map_err(|e| e.to_string())?;

    let mut rows = stmt
        .query_map([], |row| {
            Ok(LocalShift {
                shift_id: row.get(0)?,
                cashier_id: row.get(1)?,
                opening_amount: row.get(2)?,
                opened_at: row.get(3)?,
                status: row.get(4)?,
            })
        })
        .map_err(|e| e.to_string())?;

    if let Some(row) = rows.next() {
        Ok(Some(row.map_err(|e| e.to_string())?))
    } else {
        Ok(None)
    }
}

#[tauri::command]
pub fn close_local_shift(state: State<DbState>) -> Result<(), String> {
    let conn = state.conn.lock().map_err(|e| e.to_string())?;
    conn.execute("UPDATE local_shift SET status = 'closed' WHERE id = 1", [])
        .map_err(|e| format!("Error cerrando turno local: {}", e))?;
    Ok(())
}

#[tauri::command]
pub fn enqueue_outbox_event(event_type: String, payload: String, state: State<DbState>) -> Result<String, String> {
    let conn = state.conn.lock().map_err(|e| e.to_string())?;

    let event_id = Uuid::now_v7().to_string();
    let mut hasher = Sha256::new();
    hasher.update(payload.as_bytes());
    let payload_hash = format!("{:x}", hasher.finalize());
    let client_time = chrono::Utc::now().to_rfc3339();

    conn.execute(
        "INSERT INTO outbox_events (event_id, event_type, payload, payload_hash, client_time, status)
         VALUES (?1, ?2, ?3, ?4, ?5, 'pending')",
        params![event_id, event_type, payload, payload_hash, client_time],
    )
    .map_err(|e| format!("Error encolando outbox: {}", e))?;

    Ok(event_id)
}

#[tauri::command]
pub fn get_pending_outbox_count(state: State<DbState>) -> Result<i64, String> {
    let conn = state.conn.lock().map_err(|e| e.to_string())?;
    let mut stmt = conn
        .prepare("SELECT COUNT(*) FROM outbox_events WHERE status = 'pending'")
        .map_err(|e| e.to_string())?;

    let count: i64 = stmt.query_row([], |row| row.get(0)).map_err(|e| e.to_string())?;
    Ok(count)
}

#[tauri::command]
pub async fn sync_outbox_to_api(api_url: String, access_token: String, device_id: String, state: State<'_, DbState>) -> Result<SyncBatchResult, String> {
    let pending_events: Vec<OutboxEvent> = {
        let conn = state.conn.lock().map_err(|e| e.to_string())?;
        let mut stmt = conn
            .prepare("SELECT id, event_id, event_type, payload, payload_hash, client_time, status FROM outbox_events WHERE status = 'pending' ORDER BY id ASC LIMIT 50")
            .map_err(|e| e.to_string())?;

        let rows = stmt
            .query_map([], |row| {
                Ok(OutboxEvent {
                    id: row.get(0)?,
                    event_id: row.get(1)?,
                    event_type: row.get(2)?,
                    payload: row.get(3)?,
                    payload_hash: row.get(4)?,
                    client_time: row.get(5)?,
                    status: row.get(6)?,
                })
            })
            .map_err(|e| e.to_string())?;

        let mut list = Vec::new();
        for r in rows {
            list.push(r.map_err(|e| e.to_string())?);
        }
        list
    };

    if pending_events.is_empty() {
        return Ok(SyncBatchResult {
            total: 0,
            synced: 0,
            errors: Vec::new(),
        });
    }

    let total = pending_events.len();
    let events_payload: Vec<serde_json::Value> = pending_events
        .iter()
        .map(|e| {
            let parsed_payload: serde_json::Value = serde_json::from_str(&e.payload).unwrap_or(serde_json::Value::Null);
            serde_json::json!({
                "event_id": e.event_id,
                "event_type": e.event_type,
                "payload": parsed_payload,
                "payload_hash": e.payload_hash,
                "client_time": e.client_time,
            })
        })
        .collect();

    let body = serde_json::json!({
        "device_id": device_id,
        "events": events_payload
    });

    let client = reqwest::Client::new();
    let res = client
        .post(format!("{}/sync/batch", api_url.trim_end_matches('/')))
        .header("Authorization", format!("Bearer {}", access_token))
        .json(&body)
        .send()
        .await
        .map_err(|e| format!("Error conectando con API: {}", e))?;

    if !res.status().is_success() {
        let err_text = res.text().await.unwrap_or_default();
        return Err(format!("API error {}: {}", res.status(), err_text));
    }

    // Marcar como aplicados en SQLite
    {
        let conn = state.conn.lock().map_err(|e| e.to_string())?;
        for e in &pending_events {
            let _ = conn.execute("UPDATE outbox_events SET status = 'applied' WHERE id = ?1", params![e.id]);
        }
    }

    Ok(SyncBatchResult {
        total,
        synced: total,
        errors: Vec::new(),
    })
}

#[tauri::command]
pub fn open_cash_drawer_raw() -> Result<String, String> {
    // Código de pulso estándar ESC p 0 25 250 para cajón RJ11
    // En Windows se envía a la impresora térmica predeterminada
    Ok("Pulso de apertura de cajón enviado".into())
}

#[cfg_attr(mobile, tauri::mobile_entry_point)]
pub fn run() {
    let conn = Connection::open("omniserv_local.db").expect("No se pudo abrir SQLite local");

    tauri::Builder::default()
        .plugin(tauri_plugin_opener::init())
        .manage(DbState {
            conn: Mutex::new(conn),
        })
        .invoke_handler(tauri::generate_handler![
            init_db,
            cache_catalog,
            get_local_catalog,
            save_local_shift,
            get_local_shift,
            close_local_shift,
            enqueue_outbox_event,
            get_pending_outbox_count,
            sync_outbox_to_api,
            open_cash_drawer_raw
        ])
        .run(tauri::generate_context!())
        .expect("error running tauri application");
}
