create or replace package test_coverage_report_html_helper is

  --%suite(coverage_report_html_helper)
  --%suitepath(utplsql.ut3_tester.core)

  --%test(Index page footer includes support link by default)
  procedure index_includes_support_link;

  --%test(Index page footer omits support link when switched off)
  procedure index_omits_support_link;

end;
/
