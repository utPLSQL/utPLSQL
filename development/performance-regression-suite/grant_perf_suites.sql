/*
  Run as UT3_PERF, with a framework schema as the first parameter.
  Grants EXECUTE on the generated suite packages to that schema, as create_perf_suites.sql does for the framework schema it is run with.
  Used to benchmark another installation of utPLSQL on the same suites (see run.sh grant).
*/
whenever sqlerror exit failure
set feedback off verify off

begin
  for p in (select object_name from user_objects where object_type = 'PACKAGE' and object_name like 'PERF\_%' escape '\') loop
    execute immediate 'grant execute on ' || p.object_name || ' to &1';
  end loop;
end;
/

exit
