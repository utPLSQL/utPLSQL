create or replace package test_ut_executable is

  --%suite(ut_executable)
  --%suitepath(utplsql.ut3_tester.core)

  --%context(do_execute)

  --%test(Executes procedure in current schema when user was not provided)
  procedure exec_schema_package_proc;

  --%test(Executes procedure and saves dbms_output)
  procedure exec_package_proc_output;

  --%test(Executes a procedure raising exception, saves dbms_output and exception stack trace)
  procedure exec_failing_proc;

  --%test(Saves the error of a call that doesn't compile, e.g. without the arguments the procedure needs)
  procedure exec_call_not_compiled;

  --%test(Saves an error when the values of a --%testcasesource test case are no longer available)
  procedure exec_test_case_values_missing;

  --%endcontext

  --%context(form_name)

  --%test(Builds a name for the executable test)
  procedure form_name;

  --%endcontext

  procedure passing_proc;

  procedure output_proc;

  procedure throwing_proc;

  procedure proc_with_parameter(a_value number);

end;
/
