/*
  Run as UT3_DEVELOP.
  Parses the annotations of the UT3_PERF packages and saves them in the suite cache,
  so that benchmark.sql measures only the reads from the cache. Prints the time it took.
*/
whenever sqlerror exit failure
set serveroutput on size unlimited feedback off

declare
  l_start timestamp := systimestamp;
  l_items integer;
begin
  select count(*) into l_items from table(ut_runner.get_suites_info('UT3_PERF'));
  dbms_output.put_line('Suite items: ' || l_items || ', cache built in: ' || (systimestamp - l_start));
end;
/

exit
