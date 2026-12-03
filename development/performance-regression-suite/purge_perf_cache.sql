/*
  Run as UT3_DEVELOP.
  Removes the UT3_PERF packages from the annotation cache and the suite cache.
  ut_runner.purge_cache purges the annotation cache only; the rows of ut_suite_cache_package and ut_suite_cache
  are removed by the "on delete cascade" foreign keys.
*/
whenever sqlerror exit failure
set feedback off

exec ut_runner.purge_cache('UT3_PERF');

delete from ut_suite_cache_schema where object_owner = 'UT3_PERF';
commit;

exit
