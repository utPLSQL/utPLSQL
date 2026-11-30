create or replace package body test_expectation_processor is

  gc_user constant varchar2(128) := sys_context('userenv','current_schema');
  gc_long_line_package constant varchar2(128) := 'TEST_EXPECTATION_LONG_LINE';
  gc_long_line constant varchar2(4000) := 'ut.expect(1).to_equal(2); /*'||rpad('*', 3900, '*')||'*/';

  procedure who_called_expectation is
    l_stack_trace varchar2(4000);
    l_source_line varchar2(4000);
  begin
    l_stack_trace := q'[----- PL/SQL Call Stack -----
  object      line  object
  handle    number  name
34f88e4420       124  package body SCH_TEST.UT_EXPECTATION_PROCESSOR
353dfeb2f8        26  SCH_TEST.UT_EXPECTATION_RESULT
cba2493ce0       112  SCH_TEST.UT_EXPECTATION
3539881cf0        21  SCH_TEST.UT_EXPECTATION_NUMBER
351a608008         7  package body ]'||gc_user||q'[.TEST_EXPECTATION_PROCESSOR
351a608018        12  package body ]'||gc_user||q'[.TEST_EXPECTATION_PROCESSOR
351a608018        24  package body ]'||gc_user||q'[.TEST_EXPECTATION_PROCESSOR
351a6862b8         6  anonymous block
351fe31010      1825  package body SYS.DBMS_SQL
20befbe4d8       129  SCH_TEST.UT_EXECUTABLE
20befbe4d8        65  SCH_TEST.UT_EXECUTABLE
34f8ab7cd8        80  SCH_TEST.UT_TEST
34f8ab98f0        48  SCH_TEST.UT_SUITE_ITEM
34f8ab9b10        74  SCH_TEST.UT_SUITE
34f8ab98f0        48  SCH_TEST.UT_SUITE_ITEM
cba24bfad0        75  SCH_TEST.UT_LOGICAL_SUITE
353dfecf30        59  SCH_TEST.UT_RUN
34f8ab98f0        48  SCH_TEST.UT_SUITE_ITEM
357f5421e8        77  package body SCH_TEST.UT_RUNNER
357f5421e8       111  package body SCH_TEST.UT_RUNNER
20be951ab0       292  package body SCH_TEST.UT
20be951ab0       320  package body SCH_TEST.UT
]';
    ut.expect(
        ut3_develop.ut_expectation_processor.who_called_expectation(l_stack_trace)
    ).to_equal('at "'||gc_user||'.TEST_EXPECTATION_PROCESSOR", line 7 l_source_line varchar2(4000);
at "'||gc_user||'.TEST_EXPECTATION_PROCESSOR", line 12
at "'||gc_user||'.TEST_EXPECTATION_PROCESSOR", line 24');
  end;


  procedure who_called_expectation_0x is
    l_stack_trace varchar2(4000);
    l_source_line varchar2(4000);
  begin
    l_stack_trace := q'[----- PL/SQL Call Stack -----
  object      line  object
  handle    number  name
0x80e701d8        26  UT3_DEVELOP.UT_EXPECTATION_RESULT
0x85e10150       112  UT3_DEVELOP.UT_EXPECTATION
0x8b54bad8        21  UT3_DEVELOP.UT_EXPECTATION_NUMBER
0x85cfd238        20  package body UT3_DEVELOP.UT_EXAMPLETEST
0x85def380         6  anonymous block
0x85e93750      1825  package body SYS.DBMS_SQL
0x80f4f608       129  UT3_DEVELOP.UT_EXECUTABLE
0x80f4f608        65  UT3_DEVELOP.UT_EXECUTABLE
0x8a116010        76  UT3_DEVELOP.UT_TEST
0x8a3348a0        48  UT3_DEVELOP.UT_SUITE_ITEM
0x887e9948        67  UT3_DEVELOP.UT_LOGICAL_SUITE
0x8a26de20        59  UT3_DEVELOP.UT_RUN
0x8a3348a0        48  UT3_DEVELOP.UT_SUITE_ITEM
0x838d17c0        28  anonymous block
]';
    ut.expect(
        ut3_develop.ut_expectation_processor.who_called_expectation(l_stack_trace)
    ).to_be_like('at "UT3_DEVELOP.UT_EXAMPLETEST", line 20 %');
  end;

  procedure who_call_expectation_win_stack is
    l_stack_trace varchar2(4000);
    l_source_line varchar2(4000);
  begin
      l_stack_trace := q'[----- PL/SQL Call Stack -----
object      line  object
handle    number  name
00007FF8547B7D30       124  package body SCH_TEST.UT_EXPECTATION_PROCESSOR
00007FF8547B7D30        26  SCH_TEST.UT_EXPECTATION_RESULT
00007FF8547B7D30       112  SCH_TEST.UT_EXPECTATION
00007FF8547B7D30        21  SCH_TEST.UT_EXPECTATION_NUMBER
00007FF8547B7D30         7  package body SCOTT.TEST_BETWNSTR.BASIC_USAGE
00007FF81FF207B0       345  type body SCOTT.TEST_BETWNSTR.BASIC_USAGE_TYP
00007FF8544B21B8         6  anonymous block
00007FF8267FBFC8      1721  package body SYS.DBMS_SQL.EXECUTE
00007FF852BCFC68       142  type body UT3_DEVELOP.UT_EXECUTABLE.DO_EXECUTE
00007FF852BCFC68        44  type body UT3_DEVELOP.UT_EXECUTABLE.DO_EXECUTE
00007FF8512F9A90        74  type body UT3_DEVELOP.UT_EXECUTABLE_TEST.DO_EXECUTE
00007FF8512F9A90        38  type body UT3_DEVELOP.UT_EXECUTABLE_TEST.DO_EXECUTE
00007FF8231A2088        79  type body UT3_DEVELOP.UT_TEST.DO_EXECUTE
00007FF81FF207B0        49  type body UT3_DEVELOP.UT_SUITE_ITEM.DO_EXECUTE
00007FF852C83270        66  type body UT3_DEVELOP.UT_SUITE.DO_EXECUTE
00007FF82165F3B0        67  type body UT3_DEVELOP.UT_RUN.DO_EXECUTE
00007FF81FF207B0        49  type body UT3_DEVELOP.UT_SUITE_ITEM.DO_EXECUTE
00007FF8266285C0       172  package body UT3_DEVELOP.UT_RUNNER.RUN
00007FF854710538       134  package body UT3_DEVELOP.UT.RUN_AUTONOMOUS
00007FF854710538       488  package body UT3_DEVELOP.UT.RUN
00007FF854710538       623  package body UT3_DEVELOP.UT.RUN
00007FF81CFFA388         1  anonymous block]';
      ut.expect(
        ut3_develop.ut_expectation_processor.who_called_expectation(l_stack_trace)
        ).to_be_like('at "SCOTT.TEST_BETWNSTR.BASIC_USAGE", line 7 %');
  end;

  procedure create_long_line_package is
    pragma autonomous_transaction;
  begin
    execute immediate 'create or replace package '||gc_long_line_package||' is
  procedure long_line;
end;';
    execute immediate 'create or replace package body '||gc_long_line_package||' is
  procedure long_line is
  begin
    '||gc_long_line||'
  end;
end;';
  end;

  procedure drop_long_line_package is
    pragma autonomous_transaction;
  begin
    execute immediate 'drop package '||gc_long_line_package;
  end;

  procedure who_called_exp_long_line is
    l_stack_trace varchar2(4000);
    l_result      varchar2(32767);
  begin
    l_stack_trace := q'[----- PL/SQL Call Stack -----
  object      line  object
  handle    number  name
0x80e701d8        26  UT3_DEVELOP.UT_EXPECTATION_RESULT
0x85e10150       112  UT3_DEVELOP.UT_EXPECTATION
0x8b54bad8        21  UT3_DEVELOP.UT_EXPECTATION_NUMBER
0x85cfd238         4  package body ]'||gc_user||'.'||gc_long_line_package||q'[
0x85def380         6  anonymous block
]';
    l_result := ut3_develop.ut_expectation_processor.who_called_expectation(l_stack_trace);

    ut.expect( l_result ).to_equal(
      'at "'||gc_user||'.'||gc_long_line_package||'", line 4 '
      || substr( gc_long_line, 1, 500 - length('[...]') ) || '[...]'
      || chr(10) || 'at "anonymous block", line 6'
    );
  end;

  procedure who_called_exp_long_stack is
    l_stack_trace varchar2(32767);
    l_result      varchar2(32767);
  begin
    l_stack_trace := q'[----- PL/SQL Call Stack -----
  object      line  object
  handle    number  name
0x80e701d8        26  UT3_DEVELOP.UT_EXPECTATION_RESULT
0x85e10150       112  UT3_DEVELOP.UT_EXPECTATION
0x8b54bad8        21  UT3_DEVELOP.UT_EXPECTATION_NUMBER
0x85cfd238         4  package body ]'||gc_user||'.'||gc_long_line_package||chr(10);
    -- distinct callers, so the stack after the first frame is long
    for i in 1 .. 100 loop
      l_stack_trace := l_stack_trace
        || '0x85cfd238      '||to_char(1000 + i)||'  package body '||gc_user||'.'||gc_long_line_package||chr(10);
    end loop;

    l_result := ut3_develop.ut_expectation_processor.who_called_expectation(l_stack_trace);

    ut.expect( lengthb( l_result ) ).to_be_less_or_equal( 4000 );
    ut.expect( l_result ).to_be_like( 'at "'||gc_user||'.'||gc_long_line_package||'", line 4 ut.expect(1).to_equal(2); /*%' );
    ut.expect( l_result ).to_be_like( '%[...]' );
  end;

end;
/
