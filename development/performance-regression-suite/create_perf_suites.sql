/*
  Run as UT3_PERF, with the framework schema (UT3_DEVELOP) as the first parameter.
  Generates the suite packages used by benchmark.sql and grants EXECUTE on them to the framework schema,
  so that the benchmark, run as that schema, also covers the access check.

  For each area (c_areas) and module (c_modules) there are three packages:
  - perf_aAA_mMM_p1 with suitepath perf.areaAA.modMM
  - perf_aAA_mMM_p2 with suitepath perf.areaAA.modMM
  - perf_aAA_mMM_p3 with suitepath perf.areaAA.modMM.perf_aAA_mMM_p1, so it is a suite below package p1

  Each package has 38 tests:
  - 3 tests directly in the suite
  - test t_0_4 directly in the suite, with two --%testcase annotations: 2 tests, t_0_4[1] and t_0_4[2]
  - test t_0_5 directly in the suite, with --%testcasesource(test_cases): the function returns 3 test cases,
    so it is 1 item in the suite cache and 3 tests in a run
  - contexts c1, c2, c3, each with 7 tests and a nested context nN with 3 tests

  Tags:
  - package: areaAA and pkgN (N = 1, 2, 3)
  - context cN: ctxN, nested context: nested
  - test: fast (odd test numbers) or slow (even test numbers), and rare for every 10th test;
    t_0_4 is slow and t_0_5 fast, for all their test cases

  With the defaults (10 areas, 10 modules): 300 packages, 300 suites, 1800 contexts
  and 111 logical suites (perf, the areas and the modules); paths are up to 8 levels deep.
  In the suite cache: 10800 tests (36 per package), so 13011 suite items.
  In a run, with the test cases of --%testcasesource: 11400 tests (38 per package), so 13611 suite items.
*/
whenever sqlerror exit failure
set feedback off verify off

declare
  c_areas   constant integer := 10;
  c_modules constant integer := 10;
  l_name    varchar2(128);
  l_path    varchar2(1000);
  l_spec    clob;
  l_body    clob;

  -- a_test_cases: annotations added below --%tags, for a test with parameters (a_value number)
  procedure add_test(a_procedure_name varchar2, a_number integer, a_test_cases varchar2 := null) is
    l_parameters varchar2(100) := case when a_test_cases is not null then '(a_value number)' end;
  begin
    l_spec := l_spec || '  --%test' || chr(10)
      || '  --%tags(' || case when mod(a_number, 2) = 1 then 'fast' else 'slow' end
      || case when mod(a_number, 10) = 0 then ',rare' end || ')' || chr(10)
      || a_test_cases
      || '  procedure ' || a_procedure_name || l_parameters || ';' || chr(10) || chr(10);
    l_body := l_body || '  procedure ' || a_procedure_name || l_parameters || ' is begin null; end;' || chr(10);
  end;

begin
  for a in 1 .. c_areas loop
    for m in 1 .. c_modules loop
      for p in 1 .. 3 loop
        l_name := 'perf_a' || to_char(a, 'fm00') || '_m' || to_char(m, 'fm00') || '_p' || p;
        l_path := 'perf.area' || to_char(a, 'fm00') || '.mod' || to_char(m, 'fm00')
          || case when p = 3 then '.perf_a' || to_char(a, 'fm00') || '_m' || to_char(m, 'fm00') || '_p1' end;
        l_spec := 'create or replace package ' || l_name || ' as' || chr(10)
          || '  --%suite' || chr(10)
          || '  --%suitepath(' || l_path || ')' || chr(10)
          || '  --%tags(area' || to_char(a, 'fm00') || ',pkg' || p || ')' || chr(10) || chr(10);
        l_body := 'create or replace package body ' || l_name || ' as' || chr(10);
        for t in 1 .. 3 loop
          add_test('t_0_' || t, t);
        end loop;
        add_test('t_0_4', 4, '  --%testcase([1])' || chr(10) || '  --%testcase({"a_value": 2})' || chr(10));
        add_test('t_0_5', 5, '  --%testcasesource(test_cases)' || chr(10));
        l_spec := l_spec || '  function test_cases return json_array_t;' || chr(10) || chr(10);
        l_body := l_body || '  function test_cases return json_array_t is begin return json_array_t(''[[1], [2], {"a_value": 3}]''); end;' || chr(10);
        for c in 1 .. 3 loop
          l_spec := l_spec || '  --%context(Context ' || c || ')' || chr(10) || '  --%name(c' || c || ')' || chr(10)
            || '  --%tags(ctx' || c || ')' || chr(10) || chr(10);
          for t in 1 .. 7 loop
            add_test('t_' || c || '_' || t, t);
          end loop;
          l_spec := l_spec || '  --%context(Nested)' || chr(10) || '  --%name(n' || c || ')' || chr(10)
            || '  --%tags(nested)' || chr(10) || chr(10);
          for t in 8 .. 10 loop
            add_test('t_' || c || '_' || t, t);
          end loop;
          l_spec := l_spec || '  --%endcontext' || chr(10) || chr(10) || '  --%endcontext' || chr(10) || chr(10);
        end loop;
        l_spec := l_spec || 'end;';
        l_body := l_body || 'end;';
        execute immediate l_spec;
        execute immediate l_body;
        execute immediate 'grant execute on ' || l_name || ' to &1';
      end loop;
    end loop;
  end loop;
end;
/

set heading off
select 'Packages created: ' || count(*) || ', invalid: ' || count(case when status <> 'VALID' then 1 end)
  from user_objects
 where object_type = 'PACKAGE';

exit
