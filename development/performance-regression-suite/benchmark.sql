/*
  Run as UT3_DEVELOP, after create_perf_suites.sql and build_suite_cache.sql.
  Times ut_suite_cache_manager.get_suite_rows, the read of the suite cache that every run, and listing of suites, starts with.
  Each case runs c_iterations times. For each case it prints:
  - acc:     skip - the invoking user can run all packages, so there is no access check; check - with the access check
  - rows:    the number of suite items returned (suites, contexts, tests, logical suites)
  - tests:   the number of tests returned
  - hash:    a hash of the types and paths of the returned items, in order; a change means the result changed
  - best_ms:   the fastest run, in milliseconds
  - median_ms: the median of the runs: unlike the average, not moved by a single slow run
  - avg_ms:    the average of the runs
  - worst_ms:  the slowest run; usually the first one, which also parses the statements
  - stddev_ms: the standard deviation of the runs: how much the times vary, so how much a difference between two benchmarks can be noise
  Tag expressions contain "&", so substitution variables are off.
*/
set define off
set serveroutput on size unlimited feedback off lines 250
whenever sqlerror exit failure

declare
  c_iterations constant integer := 5;

  procedure run_case(a_name varchar2, a_path varchar2, a_tags varchar2 := null, a_skip_access_check boolean := true) is
    l_rows    ut_suite_cache_rows;
    l_start   timestamp;
    l_elapsed interval day to second;
    l_times   sys.odcinumberlist := sys.odcinumberlist();
    l_best    number;
    l_median  number;
    l_avg     number;
    l_worst   number;
    l_stddev  number;
    l_hash    number := 0;
    l_tests   integer := 0;
  begin
    for i in 1 .. c_iterations loop
      l_start := systimestamp;
      l_rows := ut_suite_cache_manager.get_suite_rows(
        ut_suite_cache_manager.get_schema_paths(ut_varchar2_list(a_path)), a_skip_access_check, a_tags, null
      );
      l_elapsed := systimestamp - l_start;
      l_times.extend;
      l_times(l_times.last) := extract(second from l_elapsed) * 1000 + extract(minute from l_elapsed) * 60000;
    end loop;
    select min(t.column_value), median(t.column_value), avg(t.column_value), max(t.column_value), stddev(t.column_value)
      into l_best, l_median, l_avg, l_worst, l_stddev
      from table(l_times) t;
    for i in 1 .. l_rows.count loop
      l_hash := dbms_utility.get_hash_value(l_hash || '|' || l_rows(i).self_type || ':' || l_rows(i).path, 0, 1073741824);
      if l_rows(i).self_type = 'UT_TEST' then
        l_tests := l_tests + 1;
      end if;
    end loop;
    dbms_output.put_line(
      rpad(a_name, 34) || rpad(case when a_skip_access_check then 'skip' else 'check' end, 6)
      || lpad(l_rows.count, 7) || lpad(l_tests, 7) || lpad(l_hash, 12)
      || lpad(to_char(l_best, 'fm9999990'), 9) || lpad(to_char(l_median, 'fm9999990'), 10)
      || lpad(to_char(l_avg, 'fm9999990'), 9) || lpad(to_char(l_worst, 'fm9999990'), 9)
      || lpad(to_char(l_stddev, 'fm9999990'), 10)
    );
  exception
    when others then
      dbms_output.put_line(rpad(a_name, 34) || 'ERROR ' || sqlerrm);
  end;

begin
  dbms_output.put_line(
    rpad('case', 34) || rpad('acc', 6) || lpad('rows', 7) || lpad('tests', 7) || lpad('hash', 12)
    || lpad('best_ms', 9) || lpad('median_ms', 10) || lpad('avg_ms', 9) || lpad('worst_ms', 9) || lpad('stddev_ms', 10)
  );
  run_case('schema',                          'ut3_perf');
  run_case('schema',                          'ut3_perf', a_skip_access_check => false);
  run_case('suitepath perf.area03',           'ut3_perf:perf.area03');
  run_case('suitepath perf.area0*.mod05',     'ut3_perf:perf.area0*.mod05');
  run_case('package perf_a03_m05_p1',         'ut3_perf.perf_a03_m05_p1');
  run_case('package perf_a03_m05_p3',         'ut3_perf.perf_a03_m05_p3');
  run_case('package perf_a03_m05_p3',         'ut3_perf.perf_a03_m05_p3', a_skip_access_check => false);
  run_case('test perf_a03_m05_p2.t_2_5',      'ut3_perf.perf_a03_m05_p2.t_2_5');
  run_case('testcase perf_a03_m05_p2.t_0_4',  'ut3_perf.perf_a03_m05_p2.t_0_4');
  run_case('testcase ...t_0_4[2]',            'ut3_perf.perf_a03_m05_p2.t_0_4[2]');
  run_case('source perf_a03_m05_p2.t_0_5',    'ut3_perf.perf_a03_m05_p2.t_0_5');
  run_case('source ...t_0_5[2]',              'ut3_perf.perf_a03_m05_p2.t_0_5[2]');
  run_case('tags area03&ctx2&fast',           'ut3_perf', 'area03&ctx2&fast');
  run_case('tags !slow',                      'ut3_perf', '!slow');
  run_case('tags nested&rare',                'ut3_perf', 'nested&rare');
  run_case('tags pkg1&pkg3',                  'ut3_perf', 'pkg1&pkg3');
  run_case('tags !slow',                      'ut3_perf', '!slow', a_skip_access_check => false);
  run_case('tags pkg2|rare on perf.area03',   'ut3_perf:perf.area03', 'pkg2|rare');
end;
/

exit
