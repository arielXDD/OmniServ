-- ============================================================
-- 002 — Auth & Devices
-- Usuarios, roles, sesiones, tokens refresh y dispositivos POS/móvil
-- ============================================================

-- ─── Tabla: users ────────────────────────────────────────────────────────────
CREATE TABLE users (
    id              uuid        NOT NULL DEFAULT uuid_generate_v7() PRIMARY KEY,
    tenant_id       uuid        NOT NULL REFERENCES tenants(id),
    email           text        NOT NULL,
    password_hash   text        NOT NULL,     -- bcrypt cost≥12
    full_name       text        NOT NULL,
    role            text        NOT NULL DEFAULT 'cajero'
                    CHECK (role IN ('owner', 'admin', 'cajero', 'tecnico', 'solo_agenda')),
    -- MFA
    mfa_enabled     boolean     NOT NULL DEFAULT FALSE,
    mfa_secret      text,                     -- TOTP secret cifrado (almacenado con pgcrypto)
    -- Estado
    status          text        NOT NULL DEFAULT 'active'
                    CHECK (status IN ('active', 'suspended', 'pending_verification')),
    email_verified  boolean     NOT NULL DEFAULT FALSE,
    last_login_at   timestamptz,
    -- PIN local de cajero (unlock de turno en el dispositivo, NO es auth de nube)
    pin_hash        text,
    created_at      timestamptz NOT NULL DEFAULT now(),
    updated_at      timestamptz NOT NULL DEFAULT now(),
    deleted_at      timestamptz
);

-- Email único por tenant (un mismo email puede existir en distintos tenants)
CREATE UNIQUE INDEX idx_users_email_tenant ON users (tenant_id, email) WHERE deleted_at IS NULL;
CREATE INDEX idx_users_tenant ON users (tenant_id);

CREATE TRIGGER trg_users_updated_at
    BEFORE UPDATE ON users
    FOR EACH ROW EXECUTE FUNCTION set_updated_at();

-- ─── Tabla: superadmins ───────────────────────────────────────────────────────
-- Cuentas de plataforma (no pertenecen a ningún tenant)
CREATE TABLE superadmins (
    id              uuid    NOT NULL DEFAULT uuid_generate_v7() PRIMARY KEY,
    email           text    NOT NULL UNIQUE,
    password_hash   text    NOT NULL,
    full_name       text    NOT NULL,
    mfa_enabled     boolean NOT NULL DEFAULT FALSE,
    mfa_secret      text,
    created_at      timestamptz NOT NULL DEFAULT now(),
    updated_at      timestamptz NOT NULL DEFAULT now()
);

CREATE TRIGGER trg_superadmins_updated_at
    BEFORE UPDATE ON superadmins
    FOR EACH ROW EXECUTE FUNCTION set_updated_at();

-- ─── Tabla: refresh_token_families ────────────────────────────────────────────
-- Una familia por dispositivo/sesión. Si se reusa un refresh viejo → revocar familia.
CREATE TABLE refresh_token_families (
    id          uuid        NOT NULL DEFAULT uuid_generate_v7() PRIMARY KEY,
    user_id     uuid        NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    tenant_id   uuid        NOT NULL REFERENCES tenants(id),
    device_id   uuid,                         -- NULL para sesiones web sin device registrado
    -- Sólo guardamos el hash del token (SHA-256), nunca el token plano
    token_hash  text        NOT NULL,
    -- Generación actual (se incrementa en cada rotación)
    generation  int         NOT NULL DEFAULT 1,
    audience    text        NOT NULL,          -- web | pos | mobile | admin
    expires_at  timestamptz NOT NULL,
    revoked_at  timestamptz,
    revoke_reason text,
    created_at  timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX idx_refresh_families_user ON refresh_token_families (user_id);
CREATE INDEX idx_refresh_families_token_hash ON refresh_token_families (token_hash) WHERE revoked_at IS NULL;

-- ─── Tabla: devices ──────────────────────────────────────────────────────────
-- Terminales POS (Tauri) y apps móviles (Flutter) enroladas por tenant.
-- Un device genérico nunca sincroniza contra prod.
CREATE TABLE devices (
    id              uuid    NOT NULL DEFAULT uuid_generate_v7() PRIMARY KEY,
    tenant_id       uuid    NOT NULL REFERENCES tenants(id),
    -- Usuario que registró el dispositivo (owner/admin)
    enrolled_by     uuid    REFERENCES users(id),
    name            text    NOT NULL,           -- "POS Caja 1", "Tablet Recepción"
    type            text    NOT NULL CHECK (type IN ('pos', 'mobile', 'web')),
    os_info         text,                       -- Windows 11, Android 14, etc.
    app_version     text,
    -- Pairing: código de un solo uso para enrolar
    pairing_code    text,                       -- NULL luego de enrolarse
    pairing_expires_at timestamptz,
    -- Estado
    status          text NOT NULL DEFAULT 'pending'
                    CHECK (status IN ('pending', 'active', 'revoked')),
    last_seen_at    timestamptz,
    revoked_at      timestamptz,
    revoke_reason   text,
    created_at      timestamptz NOT NULL DEFAULT now(),
    updated_at      timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX idx_devices_tenant ON devices (tenant_id);
CREATE INDEX idx_devices_pairing_code ON devices (pairing_code) WHERE pairing_code IS NOT NULL;

CREATE TRIGGER trg_devices_updated_at
    BEFORE UPDATE ON devices
    FOR EACH ROW EXECUTE FUNCTION set_updated_at();

-- ─── Tabla: permissions_override ─────────────────────────────────────────────
-- Por defecto los permisos vienen del rol. Aquí se pueden añadir o quitar
-- permisos individuales a un usuario específico.
CREATE TABLE permissions_override (
    id          uuid    NOT NULL DEFAULT uuid_generate_v7() PRIMARY KEY,
    tenant_id   uuid    NOT NULL REFERENCES tenants(id),
    user_id     uuid    NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    permission  text    NOT NULL,  -- e.g. "discount.apply", "sale.void", "cash.drawer.open"
    granted     boolean NOT NULL,  -- TRUE=otorgar, FALSE=denegar explícitamente
    created_by  uuid    REFERENCES users(id),
    created_at  timestamptz NOT NULL DEFAULT now()
);

CREATE UNIQUE INDEX idx_perm_override_user_perm ON permissions_override (tenant_id, user_id, permission);
CREATE INDEX idx_perm_override_user ON permissions_override (user_id);
