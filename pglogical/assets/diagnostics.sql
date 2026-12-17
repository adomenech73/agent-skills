\pset pager off
\timing on

SELECT subscription_name, status, provider_node, slot_name
FROM pglogical.show_subscription_status();

SELECT *
FROM pglogical.local_sync_status;

SELECT pid, usename, application_name, client_addr, backend_type, state,
       wait_event_type, wait_event, query_start, state_change
FROM pg_stat_activity
WHERE application_name ILIKE '%pglogical%'
   OR backend_type ILIKE '%logical%'
   OR backend_type ILIKE '%worker%'
ORDER BY backend_type, pid;

SELECT slot_name, plugin, slot_type, active, restart_lsn, confirmed_flush_lsn
FROM pg_replication_slots
ORDER BY slot_name;

SELECT has_function_privilege(
  'replication_login',
  'pg_catalog.pg_replication_origin_session_setup(text)',
  'EXECUTE'
) AS can_setup_replication_origin;

SELECT pg_has_role(
  'replication_login',
  'azure_pg_admin',
  'member'
) AS is_azure_pg_admin_member;

SELECT pg_get_userbyid(proowner) AS function_owner, proacl
FROM pg_proc
WHERE proname = 'pg_replication_origin_session_setup'
  AND pronamespace = 'pg_catalog'::regnamespace;
