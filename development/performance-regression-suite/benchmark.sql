/*
  Run as UT3_DEVELOP, after create_perf_suites.sql and build_suite_cache.sql.
  Times ut_suite_cache_manager.get_suite_rows, the read of the suite cache that every run, and listing of suites, starts with.
  Each case runs c_iterations times. For each case it prints:
  - acc:     skip - the invoking user can run all packages, so there is no access check; check - with the access check
  - rows:    the number of suite items returned (suites, contexts, tests, logical suites)
  - tests:   the number of tests returned
  - hash:    a hash of the types and paths of the returned items, in order; a change means the result changed
  - best_ms: the fastest of the runs, in milliseconds
  - avg_ms:  the average of the runs, in milliseconds
  Tag expressions contain "&", so substitution variables are off.
*/
set define off
set serveroutput on size unlimited feedback off lines 200
whenever sqlerror exit failure

declare
  c_iterations constant integer := 3;

  procedure run_case(a_name varchar2, a_path varchar2, a_tags varchar2 := null, a_skip_access_check boolean := true) is
    l_rows    ut_suite_cache_rows;
    l_start   timestamp;
    l_elapsed interval day to second;
    l_ms      number;
    l_best    number := 1e12;
    l_total   number := 0;
    l_hash    number := 0;
    l_tests   integer := 0;
  begin
    for i in 1 .. c_iterations loop
      l_start := systimestamp;
      l_rows := ut_suite_cache_manager.get_suite_rows(
        ut_suite_cache_manager.get_schema_paths(ut_varchar2_list(a_path)), a_skip_access_check, a_tags, null
      );
      l_elapsed := systimestamp - l_start;
      l_ms := extract(second from l_elapsed) * 1000 + extract(minute from l_elapsed) * 60000;
      l_best := least(l_best, l_ms);
      l_total := l_total + l_ms;
    end loop;
    for i in 1 .. l_rows.count loop
      l_hash := dbms_utility.get_hash_value(l_hash || '|' || l_rows(i).self_type || ':' || l_rows(i).path, 0, 1073741824);
      if l_rows(i).self_type = 'UT_TEST' then
        l_tests := l_tests + 1;
      end if;
    end loop;
    dbms_output.put_line(
      rpad(a_name, 34) || rpad(case when a_skip_access_check then 'skip' else 'check' end, 6)
      || lpad(l_rows.count, 7) || lpad(l_tests, 7) || lpad(l_hash, 12)
      || lpad(to_char(l_best, 'fm9999990'), 9) || lpad(to_char(l_total / c_iterations, 'fm9999990'), 9)
    );
  exception
    when others then
      dbms_output.put_line(rpad(a_name, 34) || 'ERROR ' || sqlerrm);
  end;

begin
  dbms_output.put_line(
    rpad('case', 34) || rpad('acc', 6) || lpad('rows', 7) || lpad('tests', 7) || lpad('hash', 12)
    || lpad('best_ms', 9) || lpad('avg_ms', 9)
  );
  run_case('schema',                          'ut3_perf');
  run_case('schema',                          'ut3_perf', a_skip_access_check => false);
  run_case('suitepath perf.area03',           'ut3_perf:perf.area03');
  run_case('suitepath perf.area0*.mod05',     'ut3_perf:perf.area0*.mod05');
  run_case('package perf_a03_m05_p1',         'ut3_perf.perf_a03_m05_p1');
  run_case('package perf_a03_m05_p3',         'ut3_perf.perf_a03_m05_p3');
  run_case('package perf_a03_m05_p3',         'ut3_perf.perf_a03_m05_p3', a_skip_access_check => false);
  run_case('test perf_a03_m05_p2.t_2_5',      'ut3_perf.perf_a03_m05_p2.t_2_5');
  run_case('tags area03&ctx2&fast',           'ut3_perf', 'area03&ctx2&fast');
  run_case('tags !slow',                      'ut3_perf', '!slow');
  run_case('tags nested&rare',                'ut3_perf', 'nested&rare');
  run_case('tags pkg1&pkg3',                  'ut3_perf', 'pkg1&pkg3');
  run_case('tags !slow',                      'ut3_perf', '!slow', a_skip_access_check => false);
  run_case('tags pkg2|rare on perf.area03',   'ut3_perf:perf.area03', 'pkg2|rare');
end;
/

exit
