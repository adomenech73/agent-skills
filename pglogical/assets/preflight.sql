\pset pager off

SELECT version();
SHOW wal_level;
SHOW shared_preload_libraries;
SHOW max_worker_processes;
SHOW max_replication_slots;
SHOW max_wal_senders;
SHOW max_logical_replication_workers;
SHOW azure.extensions;

SELECT extname, extversion
FROM pg_extension
WHERE extname IN ('pglogical', 'pg_trgm')
ORDER BY extname;

SELECT rolname, rolcanlogin, rolreplication
FROM pg_roles
WHERE rolname = 'replication_login';

SELECT slot_name, plugin, slot_type, active, restart_lsn
FROM pg_replication_slots;
