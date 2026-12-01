create or replace package body test_tap_reporter as

  gc_boilerplate_suitepath_expression constant varchar2(300) := 'TAP version 14\s*1..1\s*# Subtest: org\s{5}1..1\s{5}# Subtest: utplsql\s{9}1..1\s{9}# Subtest: tests\s{13}1..1\s{13}# Subtest: helpers\s{17}1..1\s{17}# Subtest: A suite for testing different outcomes from reporters';


  procedure compile_tests as
    pragma autonomous_transaction;
  begin

    execute immediate q'[
      create or replace package test_tap_escaping as
        --%suite(Some \ and # to be escaped)

        --%test(Even more \\ and multiple ###)
        procedure more_escaping;

        --%test(Disabled test)
        --%disabled(With \ and # in skip reason)
        procedure not_skipping_escapes;

        --%test(Escaped Comments)
        procedure escaped_comments;

        --%context(Some context)

        --%test(Another disabled test)
        --%disabled
        procedure another_disabled_test;

        --%endcontext
      end test_tap_escaping;
    ]';

    execute immediate q'[
      create or replace package body test_tap_escaping as
          
        procedure more_escaping as
        begin
          ut.expect(1).to_equal(1);
        end more_escaping;

        
        procedure not_skipping_escapes as
        begin
          ut.expect(10).to_equal(1);
        end not_skipping_escapes;

        procedure escaped_comments as
        begin
          dbms_output.put_line('This \ and # should not be escaped, and this not as well!!!');
          ut.expect(1).to_equal(1);
        end escaped_comments;

        procedure another_disabled_test as
        begin
          ut.expect(10).to_equal(1);
        end;
      end test_tap_escaping;
    ]';

  end compile_tests;


  procedure simple_succeeding_test as
    l_output_data       ut3_develop.ut_varchar2_list;
    l_expected          varchar2(32767);
  begin
    l_expected := gc_boilerplate_suitepath_expression || '\s{21}1..1\s{21}# <!beforeall!>\s{21}# Subtest: A description of some context\s{25}1..1\s{25}ok - passing_test\s{25}# <!beforeeach!>\s{25}# <!beforetest!>\s{25}# <!passing test!>\s{25}# <!aftertest!>\s{25}# <!aftereach!>\s{21}# <!afterall!>\sok - org\s*';

    select *
      bulk collect into l_output_data
    from table(ut3_develop.ut.run('test_reporters.passing_test',ut3_develop.ut_tap_reporter()));

    ut.expect(ut3_tester_helper.main_helper.table_to_clob(l_output_data)).to_match(l_expected);
  end simple_succeeding_test;

  procedure simple_failing_test as
    l_output_data       ut3_develop.ut_varchar2_list;
    l_expected          varchar2(32767);
  begin
    l_expected := gc_boilerplate_suitepath_expression || q'[\s{21}1..1\s{21}# <!beforeall!>\s{21}not ok - a test with failing assertion\s{23}---\s{23}message: '"Fails as values are different"'\s{23}severity: fail\s{23}...\s{21}# <!beforeeach!>\s{21}# <!failing test!>\s{21}# <!aftereach!>\s{21}# <!afterall!>\snot ok - org\s*]';

    select *
      bulk collect into l_output_data
    from table(ut3_develop.ut.run('test_reporters.failing_test',ut3_develop.ut_tap_reporter()));

    ut.expect(ut3_tester_helper.main_helper.table_to_clob(l_output_data)).to_match(l_expected);
  end simple_failing_test;


  procedure simple_erroring_test as
    l_output_data       ut3_develop.ut_varchar2_list;
    l_expected          varchar2(32767);
  begin
    l_expected := gc_boilerplate_suitepath_expression || q'[\s{21}1..1\s{21}# <!beforeall!>\s{21}not ok - a test raising unhandled exception\s{23}---\s{23}message: |\s{25ORA-06502: .*\s{25}ORA-06512: at line [[:digit:]]+\s{23}severity: error\s{23}...\s{21}# <!beforeeach!>\s{21}# <!erroring test!>\s{21}# <!aftereach!>\s{21}# <!afterall!>\snot ok - org\s*]';

    select *
      bulk collect into l_output_data
    from table(ut3_develop.ut.run('test_reporters.erroring_test',ut3_develop.ut_tap_reporter()));

    ut.expect(ut3_tester_helper.main_helper.table_to_clob(l_output_data)).to_match(l_expected);
  end simple_erroring_test;


  procedure disabled_test as
    l_output_data       ut3_develop.ut_varchar2_list;
    l_expected          varchar2(32767);
  begin
    l_expected := gc_boilerplate_suitepath_expression || q'[\s{21}1..1\s{21}# <!beforeall!>\s{21}ok - a disabled test # SKIP: Disabled for testing purpose\s{21}# <!afterall!>\sok - org\s*]';

    select *
      bulk collect into l_output_data
    from table(ut3_develop.ut.run('test_reporters.disabled_test',ut3_develop.ut_tap_reporter()));

    ut.expect(ut3_tester_helper.main_helper.table_to_clob(l_output_data)).to_match(l_expected);
  end disabled_test;


  procedure disabled_test_no_description as
    l_output_data       ut3_develop.ut_varchar2_list;
    l_expected          varchar2(32767);
  begin
    l_expected := gc_boilerplate_suitepath_expression || q'[\s{21}1..1\s{21}# <!beforeall!>\s{21}ok - a disabled test with no reason # SKIP\s{21}# <!afterall!>\sok - org\s*]';

    select *
      bulk collect into l_output_data
    from table(ut3_develop.ut.run('test_reporters.disabled_test_no_reason',ut3_develop.ut_tap_reporter()));

    ut.expect(ut3_tester_helper.main_helper.table_to_clob(l_output_data)).to_match(l_expected);
  end disabled_test_no_description;


  procedure multiple_tests_different_outcome as
    l_output_data       ut3_develop.ut_varchar2_list;
    l_expected          varchar2(32767);
  begin
    l_expected := q'[TAP version 14\s*1..1\s*# Subtest: org.*# Subtest: A suite.*\s{21}1..5\s{21}# <!beforeall!>\s{21}# Subtest: A desc.*\s{25}1..1\s{25}ok - passing_test\s{25}# <!beforeeach!>\s{25}# <!beforet.*\s{25}# <!aftereach!>\s{21}not ok - a test w.*\s{23}---\s{23}message:.*\s{21}# <!beforeeach!>.*\s{21}# <!aftereach!>not ok - a test rai.*\s{23}---\s{23}message: |.*ok - a disabled test # SKIP: Disabled for testing purpose.*ok - a dis.* # SKIP\s{21}# <!afterall!>\snot ok - org\s*]';

    select *
      bulk collect into l_output_data
    from table(ut3_develop.ut.run('test_reporters',ut3_develop.ut_tap_reporter()));

    ut.expect(ut3_tester_helper.main_helper.table_to_clob(l_output_data)).to_match(l_expected, 'n');
  end multiple_tests_different_outcome;


  procedure escape_suite_name as
    l_output_data       ut3_develop.ut_varchar2_list;
    l_expected          varchar2(32767);
  begin
    l_expected := q'[%# Subtest: Some \\ and \# to be escaped%ok - Some \\ and \# to be escaped%]';

    select *
      bulk collect into l_output_data
    from table(ut3_develop.ut.run('test_tap_escaping.more_escaping',ut3_develop.ut_tap_reporter()));

    ut.expect(ut3_tester_helper.main_helper.table_to_clob(l_output_data)).to_be_like(l_expected);
  end escape_suite_name;


  procedure escape_multiple_characters_test_name as
    l_output_data       ut3_develop.ut_varchar2_list;
    l_expected          varchar2(32767);
  begin
    l_expected := q'[%ok - Even more \\\\ and multiple \#\#\#%]';

    select *
      bulk collect into l_output_data
    from table(ut3_develop.ut.run('test_tap_escaping.more_escaping',ut3_develop.ut_tap_reporter()));

    ut.expect(ut3_tester_helper.main_helper.table_to_clob(l_output_data)).to_be_like(l_expected);
  end escape_multiple_characters_test_name;


  procedure special_characters_in_disabled_reason as
    l_output_data       ut3_develop.ut_varchar2_list;
    l_expected          varchar2(32767);
  begin
    l_expected := q'[%ok - Disabled test # SKIP: With \\ and \# in skip reason%]';

    select *
      bulk collect into l_output_data
    from table(ut3_develop.ut.run('test_tap_escaping.not_skipping_escapes',ut3_develop.ut_tap_reporter()));

    ut.expect(ut3_tester_helper.main_helper.table_to_clob(l_output_data)).to_be_like(l_expected);
  end special_characters_in_disabled_reason;


  procedure special_characters_in_comment as
    l_output_data       ut3_develop.ut_varchar2_list;
    l_expected          varchar2(32767);
  begin
    l_expected := q'[%ok - Escaped Comments%# This \ and # should not be escaped, and this not as well!!!%]';

    select *
      bulk collect into l_output_data
    from table(ut3_develop.ut.run('test_tap_escaping.escaped_comments',ut3_develop.ut_tap_reporter()));

    ut.expect(ut3_tester_helper.main_helper.table_to_clob(l_output_data)).to_be_like(l_expected);
  end special_characters_in_comment;


  procedure context_as_commented_subtests as
    l_output_data       ut3_develop.ut_varchar2_list;
    l_expected          varchar2(32767);
  begin
    l_expected := q'[%# Subtest: A suite for testing different outcomes from reporters%# Subtest: A description of some context%]';

    select *
      bulk collect into l_output_data
    from table(ut3_develop.ut.run('test_reporters.passing_test',ut3_develop.ut_tap_reporter()));

    ut.expect(ut3_tester_helper.main_helper.table_to_clob(l_output_data)).to_be_like(l_expected);

  end context_as_commented_subtests;


  procedure suitepath_as_chopped_subtests as
    l_output_data       ut3_develop.ut_varchar2_list;
    l_expected          varchar2(32767);
  begin
    l_expected := q'[.*# Subtest: org.*1\s{5}# Subtest: utplsql.*1\s{9}# Subtest: tests.*1\s{13}# Subtest: helpers.*1\s{17}# Subtest: A suite for testing different outcomes from reporters.*]';
    
    select *
      bulk collect into l_output_data
    from table(ut3_develop.ut.run('test_reporters.passing_test',ut3_develop.ut_tap_reporter()));

    ut.expect(ut3_tester_helper.main_helper.table_to_clob(l_output_data)).to_match(l_expected, 'n');

  end suitepath_as_chopped_subtests;


  procedure include_context_with_skipped_tests as
    l_output_data       ut3_develop.ut_varchar2_list;
    l_expected          varchar2(32767);
  begin
    l_expected := q'[%# Subtest: Some context%]';
    
    select *
      bulk collect into l_output_data
    from table(ut3_develop.ut.run('test_tap_escaping.another_disabled_test',ut3_develop.ut_tap_reporter()));

    ut.expect(ut3_tester_helper.main_helper.table_to_clob(l_output_data)).to_be_like(l_expected);

  end include_context_with_skipped_tests;

  procedure support_line_as_last_comment as
    l_output_data       ut3_develop.ut_varchar2_list;
  begin
    select *
      bulk collect into l_output_data
    from table(ut3_develop.ut.run('test_reporters.passing_test',ut3_develop.ut_tap_reporter()));

    ut.expect(ut3_tester_helper.main_helper.table_to_clob(l_output_data)).to_be_like('%' || chr(10) || '# ' || reporters.gc_support_line);
  end support_line_as_last_comment;

  procedure support_line_switched_off as
    l_output_data       ut3_develop.ut_varchar2_list;
  begin
    select *
      bulk collect into l_output_data
    from table(ut3_develop.ut.run('test_reporters.passing_test',ut3_develop.ut_tap_reporter(), a_support_info => 0));

    ut.expect(ut3_tester_helper.main_helper.table_to_clob(l_output_data)).not_to_be_like('%' || reporters.gc_support_line || '%');
  end support_line_switched_off;


  procedure drop_help_tests as
    pragma autonomous_transaction;
  begin
    execute immediate 'drop package test_tap_escaping';
  end drop_help_tests;
end test_tap_reporter;
/