/*
  Run as SYS (as sysdba), right after benchmark.sql, with the framework schema as the first parameter.
  Lists the statements of that schema that read the suite cache, slowest first, with their average time per execution.
  The averages include all executions since the statements were last parsed. Recompiling a package does not reset
  the cursors of its unchanged statements, so flush the shared pool before the benchmark to see one version only.
*/
set feedback off verify off lines 250 pages 100
col sql_text for a90

select s.sql_id, s.child_number, s.executions,
       round(s.elapsed_time / 1000 / nullif(s.executions, 0), 2) as ms_per_exec,
       round(s.cpu_time / 1000 / nullif(s.executions, 0), 2) as cpu_ms_per_exec,
       round(s.buffer_gets / nullif(s.executions, 0)) as gets_per_exec,
       substr(regexp_replace(s.sql_text, '\s+', ' '), 1, 90) as sql_text
  from v$sql s
 where s.parsing_schema_name = upper('&1')
   and s.executions > 0
   and upper(s.sql_text) like '%UT_SUITE_CACHE%'
   and s.sql_text not like '%v$sql%'
 order by s.elapsed_time desc
 fetch first 15 rows only;

exit
