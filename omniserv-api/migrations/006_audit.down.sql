-- 006 DOWN — Revertir Audit
DROP VIEW IF EXISTS alert_events;
DROP FUNCTION IF EXISTS audit_log(uuid,uuid,text,uuid,text,text,uuid,jsonb,text);
DROP TABLE IF EXISTS audit_logs;
