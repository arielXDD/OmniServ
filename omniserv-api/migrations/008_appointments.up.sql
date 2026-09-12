-- ============================================================
-- 008 — Appointments & Agenda
-- Citas, servicios agendados, horarios de personal y bloqueos
-- ============================================================

-- ─── Tabla: staff_schedules ──────────────────────────────────────────────────
-- Horarios de trabajo por profesional/técnico
CREATE TABLE staff_schedules (
    id          uuid        NOT NULL DEFAULT uuid_generate_v7() PRIMARY KEY,
    tenant_id   uuid        NOT NULL REFERENCES tenants(id) ON DELETE CASCADE,
    user_id     uuid        NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    day_of_week int         NOT NULL CHECK (day_of_week BETWEEN 0 AND 6), -- 0=Domingo, 6=Sábado
    start_time  time        NOT NULL,
    end_time    time        NOT NULL,
    is_active   boolean     NOT NULL DEFAULT TRUE,
    created_at  timestamptz NOT NULL DEFAULT now(),
    updated_at  timestamptz NOT NULL DEFAULT now(),
    CONSTRAINT chk_schedule_time CHECK (start_time < end_time)
);

CREATE INDEX idx_staff_schedules_tenant_user ON staff_schedules (tenant_id, user_id, day_of_week);

CREATE TRIGGER trg_staff_schedules_updated_at
    BEFORE UPDATE ON staff_schedules
    FOR EACH ROW EXECUTE FUNCTION set_updated_at();

-- ─── Tabla: appointments ──────────────────────────────────────────────────────
-- Citas agendadas
CREATE TABLE appointments (
    id              uuid        NOT NULL DEFAULT uuid_generate_v7() PRIMARY KEY,
    tenant_id       uuid        NOT NULL REFERENCES tenants(id) ON DELETE CASCADE,
    customer_id     uuid        REFERENCES customers(id),
    staff_id        uuid        NOT NULL REFERENCES users(id),
    scheduled_start timestamptz NOT NULL,
    scheduled_end   timestamptz NOT NULL,
    status          text        NOT NULL DEFAULT 'scheduled'
                    CHECK (status IN ('scheduled', 'confirmed', 'in_progress', 'completed', 'cancelled', 'no_show')),
    sale_id         uuid        REFERENCES sales(id),  -- vinculación cuando se cobra en POS
    notes           text,
    cancellation_reason text,
    created_at      timestamptz NOT NULL DEFAULT now(),
    updated_at      timestamptz NOT NULL DEFAULT now(),
    CONSTRAINT chk_appointment_time CHECK (scheduled_start < scheduled_end)
);

CREATE INDEX idx_appointments_tenant_staff ON appointments (tenant_id, staff_id, scheduled_start);
CREATE INDEX idx_appointments_tenant_status ON appointments (tenant_id, status);

CREATE TRIGGER trg_appointments_updated_at
    BEFORE UPDATE ON appointments
    FOR EACH ROW EXECUTE FUNCTION set_updated_at();

-- ─── Tabla: appointment_items ─────────────────────────────────────────────────
-- Servicios o ítems incluidos en la cita
CREATE TABLE appointment_items (
    id              uuid        NOT NULL DEFAULT uuid_generate_v7() PRIMARY KEY,
    appointment_id  uuid        NOT NULL REFERENCES appointments(id) ON DELETE CASCADE,
    tenant_id       uuid        NOT NULL REFERENCES tenants(id) ON DELETE CASCADE,
    item_id         uuid        NOT NULL REFERENCES items(id),
    duration_minutes int        NOT NULL DEFAULT 30,
    price           numeric(12,4) NOT NULL DEFAULT 0,
    created_at      timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX idx_appointment_items_appointment ON appointment_items (appointment_id);

-- ─── RLS para nuevas tablas ───────────────────────────────────────────────────
ALTER TABLE staff_schedules ENABLE ROW LEVEL SECURITY;
CREATE POLICY tenant_isolation ON staff_schedules
    USING (tenant_id = current_tenant_id());

ALTER TABLE appointments ENABLE ROW LEVEL SECURITY;
CREATE POLICY tenant_isolation ON appointments
    USING (tenant_id = current_tenant_id());

ALTER TABLE appointment_items ENABLE ROW LEVEL SECURITY;
CREATE POLICY tenant_isolation ON appointment_items
    USING (tenant_id = current_tenant_id());

GRANT SELECT, INSERT, UPDATE, DELETE ON staff_schedules, appointments, appointment_items TO omniserv_app;
