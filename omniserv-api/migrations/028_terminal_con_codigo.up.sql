-- D.37: activar el punto de venta de escritorio, web o PWA con el código de activación
-- (el mismo OMNI-XXXX-XXXX-XXXX de la app de Android). El código vincula la terminal y
-- cada persona entra después con su PIN, como en el teléfono.
--
-- La terminal guarda un secreto aleatorio; aquí solo su SHA-256. Sin ese secreto no se
-- puede probar un PIN contra la terminal (el device_id solo no basta).
-- activation_code_id dice con qué código se activó: si lo emitió el pago (created_by NULL),
-- el dueño sin PIN puede crearlo en esa terminal; los códigos que reparte el dueño en
-- Ajustes no dan ese permiso.
ALTER TABLE devices
    ADD COLUMN IF NOT EXISTS terminal_secret_hash text DEFAULT NULL,
    ADD COLUMN IF NOT EXISTS activation_code_id   uuid DEFAULT NULL REFERENCES activation_codes(id);

COMMENT ON COLUMN devices.terminal_secret_hash IS 'SHA-256 del secreto de la terminal activada con código (D.37). NULL en terminales vinculadas de otra forma.';
COMMENT ON COLUMN devices.activation_code_id   IS 'Código de activación con el que se activó la terminal (D.37).';
