/*
  Run as the framework schema, after create_perf_suites.sql and build_suite_cache.sql, with the number of runs per case as the first parameter.
  Times ut_suite_manager.configure_execution_by_path: the step of ut.run that builds the suites to run,
  from checking the cache is up to date to the suite objects ready to execute.
  The procedure exists with the same parameters in utPLSQL versions before the benchmark, so it can compare them.
  The framework decides on the access check: the framework schema has EXECUTE on the UT3_PERF packages, not EXECUTE ANY PROCEDURE.
  For each case it prints:
  - items: the number of suite items built (logical suites, suites, contexts, tests)
  - tests: the number of tests built
  - hash:  a hash of the types and paths of the items, depth first; a change means the result changed
  - best_ms, median_ms, avg_ms, worst_ms, stddev_ms: as in benchmark.sql
*/
set define on verify off
whenever sqlerror exit failure
variable iterations number
exec :iterations := &1
-- Tag expressions contain "&", so substitution variables are off from here.
set define off
set serveroutput on size unlimited feedback off lines 250

declare
  c_iterations constant integer := :iterations;

  procedure add_items(a_items ut_suite_items, a_hash in out number, a_count in out integer, a_tests in out integer) is
  begin
    if a_items is null then
      return;
    end if;
    for i in 1 .. a_items.count loop
      a_hash  := dbms_utility.get_hash_value(a_hash || '|' || a_items(i).self_type || ':' || a_items(i).path, 0, 1073741824);
      a_count := a_count + 1;
      if a_items(i) is of (ut_test) then
        a_tests := a_tests + 1;
      else
        add_items(treat(a_items(i) as ut_logical_suite).items, a_hash, a_count, a_tests);
      end if;
    end loop;
  end;

  procedure run_case(a_name varchar2, a_path varchar2, a_tags varchar2 := null) is
    l_suites  ut_suite_items;
    l_start   timestamp;
    l_elapsed interval day to second;
    l_times   sys.odcinumberlist := sys.odcinumberlist();
    l_best    number;
    l_median  number;
    l_avg     number;
    l_worst   number;
    l_stddev  number;
    l_hash    number := 0;
    l_count   integer := 0;
    l_tests   integer := 0;
  begin
    for i in 1 .. c_iterations loop
      l_start := systimestamp;
      ut_suite_manager.configure_execution_by_path(ut_varchar2_list(a_path), l_suites, null, a_tags);
      l_elapsed := systimestamp - l_start;
      l_times.extend;
      l_times(l_times.last) := extract(second from l_elapsed) * 1000 + extract(minute from l_elapsed) * 60000
                               + extract(hour from l_elapsed) * 3600000;
    end loop;
    select min(t.column_value), median(t.column_value), avg(t.column_value), max(t.column_value), stddev(t.column_value)
      into l_best, l_median, l_avg, l_worst, l_stddev
      from table(l_times) t;
    add_items(l_suites, l_hash, l_count, l_tests);
    dbms_output.put_line(
      rpad(a_name, 34)
      || lpad(l_count, 7) || lpad(l_tests, 7) || lpad(l_hash, 12)
      || lpad(to_char(l_best, 'fm99999990'), 9) || lpad(to_char(l_median, 'fm99999990'), 10)
      || lpad(to_char(l_avg, 'fm99999990'), 9) || lpad(to_char(l_worst, 'fm99999990'), 9)
      || lpad(to_char(l_stddev, 'fm99999990'), 10)
    );
  exception
    when others then
      dbms_output.put_line(rpad(a_name, 34) || 'ERROR ' || sqlerrm);
  end;

begin
  dbms_output.put_line(
    rpad('case', 34) || lpad('items', 7) || lpad('tests', 7) || lpad('hash', 12)
    || lpad('best_ms', 9) || lpad('median_ms', 10) || lpad('avg_ms', 9) || lpad('worst_ms', 9) || lpad('stddev_ms', 10)
  );
  run_case('schema',                          'ut3_perf');
  run_case('suitepath perf.area03',           'ut3_perf:perf.area03');
  run_case('suitepath perf.area0*.mod05',     'ut3_perf:perf.area0*.mod05');
  run_case('package perf_a03_m05_p1',         'ut3_perf.perf_a03_m05_p1');
  run_case('package perf_a03_m05_p3',         'ut3_perf.perf_a03_m05_p3');
  run_case('test perf_a03_m05_p2.t_2_5',      'ut3_perf.perf_a03_m05_p2.t_2_5');
  run_case('testcase perf_a03_m05_p2.t_0_4',  'ut3_perf.perf_a03_m05_p2.t_0_4');
  run_case('testcase ...t_0_4[2]',            'ut3_perf.perf_a03_m05_p2.t_0_4[2]');
  run_case('source perf_a03_m05_p2.t_0_5',    'ut3_perf.perf_a03_m05_p2.t_0_5');
  run_case('source ...t_0_5[2]',              'ut3_perf.perf_a03_m05_p2.t_0_5[2]');
  run_case('tags area03&ctx2&fast',           'ut3_perf', 'area03&ctx2&fast');
  run_case('tags !slow',                      'ut3_perf', '!slow');
  run_case('tags nested&rare',                'ut3_perf', 'nested&rare');
  run_case('tags pkg1&pkg3',                  'ut3_perf', 'pkg1&pkg3');
  run_case('tags pkg2|rare on perf.area03',   'ut3_perf:perf.area03', 'pkg2|rare');
end;
/

exit
