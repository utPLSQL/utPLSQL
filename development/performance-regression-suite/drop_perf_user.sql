/*
  Run as SYS (as sysdba), after purge_perf_cache.sql.
  Drops the user UT3_PERF.
*/
whenever sqlerror exit failure
set feedback off

drop user ut3_perf cascade;

exit
