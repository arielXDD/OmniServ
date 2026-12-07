-- "Mi cuenta": generar una clave de activación nueva para un negocio pagado.
-- La clave solo se guarda como HMAC, así que no se puede volver a mostrar: si el
-- dueño la pierde, genera otra. La anterior se revoca (los equipos ya activados
-- siguen funcionando) y la nueva tiene los lugares que quedaban libres del plan.
CREATE OR REPLACE FUNCTION buyer_new_activation_code(
    p_token_hash text,
    p_order_id   uuid,
    p_code_hash  text,
    p_code_hint  text
) RETURNS TABLE (status text, seats int, used int)
LANGUAGE plpgsql VOLATILE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_tenant uuid;
    c        record;
    v_free   int;
BEGIN
    SELECT o.tenant_id INTO v_tenant
      FROM billing_orders o
      JOIN buyer_sessions s ON s.email = o.email
     WHERE s.token_hash = p_token_hash AND s.expires_at > now()
       AND o.id = p_order_id AND o.status = 'provisioned' AND o.tenant_id IS NOT NULL;
    IF v_tenant IS NULL THEN
        status := 'not_found'; seats := 0; used := 0;
        RETURN NEXT; RETURN;
    END IF;

    -- La clave vigente del pago (la que creó el sistema, no un empleado).
    SELECT ac.id, ac.template, ac.modules, ac.max_devices, ac.used_devices INTO c
      FROM activation_codes ac
     WHERE ac.tenant_id = v_tenant AND ac.created_by IS NULL AND ac.revoked_at IS NULL
     ORDER BY ac.created_at DESC
     LIMIT 1
     FOR UPDATE;
    IF c.id IS NULL THEN
        status := 'not_found'; seats := 0; used := 0;
        RETURN NEXT; RETURN;
    END IF;

    v_free := c.max_devices - c.used_devices;
    IF v_free <= 0 THEN
        status := 'full'; seats := c.max_devices; used := c.used_devices;
        RETURN NEXT; RETURN;
    END IF;

    UPDATE activation_codes SET revoked_at = now() WHERE id = c.id;
    INSERT INTO activation_codes (tenant_id, code_hash, code_hint, template, modules, max_devices, expires_at)
    VALUES (v_tenant, p_code_hash, p_code_hint, c.template, c.modules, v_free, now() + interval '365 days');

    INSERT INTO audit_logs (tenant_id, actor_type, action, resource_type, metadata, severity)
    VALUES (v_tenant, 'system', 'activation.code_reissued_from_account', 'activation_code',
            jsonb_build_object('free_seats', v_free), 'warning');

    status := 'ok'; seats := v_free; used := 0;
    RETURN NEXT;
END;
$$;

REVOKE ALL ON FUNCTION buyer_new_activation_code(text, uuid, text, text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION buyer_new_activation_code(text, uuid, text, text) TO omniserv_app;
