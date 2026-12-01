create or replace package test_documentation_reporter as

  --%suite(ut_documentation_reporter)
  --%suitepath(utplsql.test_user.reporters)

  --%test(Report produces expected output)
  procedure report_produces_expected_out;

  --%test(Prints support line after the run summary)
  procedure report_prints_support_line;

  --%test(Omits support line when switched off)
  procedure report_omits_support_line;

end;
/
