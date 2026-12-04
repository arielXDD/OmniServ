# Ensayo del PMV con datos de práctica

Scripts del documento `doc/academico/PRUEBA_MAGO_DE_OZ_Y_SISTEMA_OMNISERV.docx` (2026-11-17). Requieren la API y el panel web corriendo en local y un superadmin de prueba.

1. `node practica.mjs <dir> <sa_email> <archivo_con_password>` — crea "Barbería El Ensayo" y corre los casos P01–P37 (`resultados.json`).
2. `python mago_oz.py <dir> <sa_email> <archivo_con_password>` — ensayo de Mago de Oz (5 reservas) y capturas del sistema (`woz.json`).
3. `python datos_bd.py <dir> <tenant_id> <db_user> <db_name>` — capturas de las tablas en PostgreSQL.
4. `node gen_word.js <dir> <salida.docx> "<resumen flutter test>"` — genera el Word.

Solo desarrollo: crean datos ficticios y usan la cuenta demo. Las corridas repetidas disparan los límites de intentos (claves `rl:*` en Redis).
