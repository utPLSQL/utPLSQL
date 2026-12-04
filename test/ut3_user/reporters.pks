create or replace package reporters is

  gc_support_line constant varchar2(200) := 'Using utPLSQL at work? Get support and help keep it maintained: https://utplsql.org/support';

  --%suite
  --%suitepath(utplsql.test_user)

  --%beforeall
  procedure reporters_setup;

  --%afterall
  procedure reporters_cleanup;

  procedure check_xml_encoding_included(
    a_reporter             ut3_develop.ut_reporter_base,
    a_client_character_set varchar2
  );

  procedure check_xml_failure_escaped(
    a_reporter ut3_develop.ut_reporter_base
  );

end reporters;
/
