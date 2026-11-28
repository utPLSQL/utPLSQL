create or replace package body test_expectation_processor is

  gc_user constant varchar2(128) := sys_context('userenv','current_schema');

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

  procedure get_status_returns_running_max is
    l_result1 ut3_develop.ut_expectation_result;
    l_result2 ut3_develop.ut_expectation_result;
    l_result3 ut3_develop.ut_expectation_result;
  begin
    ut3_develop.ut_expectation_processor.clear_expectations();

    -- Initial status should be success
    ut.expect(ut3_develop.ut_expectation_processor.get_status()).to_equal(ut3_develop.ut_utils.gc_success);

    -- Add a success expectation - status should remain success
    l_result1 := ut3_develop.ut_expectation_processor.acquire_result(ut3_develop.ut_utils.gc_success, 'Test 1', 'Message 1');
    ut3_develop.ut_expectation_processor.add_expectation_result(l_result1);
    ut.expect(ut3_develop.ut_expectation_processor.get_status()).to_equal(ut3_develop.ut_utils.gc_success);

    -- Add a failure expectation - status should become failure
    l_result2 := ut3_develop.ut_expectation_processor.acquire_result(ut3_develop.ut_utils.gc_failure, 'Test 2', 'Message 2');
    ut3_develop.ut_expectation_processor.add_expectation_result(l_result2);
    ut.expect(ut3_develop.ut_expectation_processor.get_status()).to_equal(ut3_develop.ut_utils.gc_failure);

    -- Add an error expectation - status should become error (highest)
    l_result3 := ut3_develop.ut_expectation_processor.acquire_result(ut3_develop.ut_utils.gc_error, 'Test 3', 'Message 3');
    ut3_develop.ut_expectation_processor.add_expectation_result(l_result3);
    ut.expect(ut3_develop.ut_expectation_processor.get_status()).to_equal(ut3_develop.ut_utils.gc_error);

    ut3_develop.ut_expectation_processor.clear_expectations();
  end;

  procedure acquire_result_returns_pooled_object is
    l_result1 ut3_develop.ut_expectation_result;
    l_result2 ut3_develop.ut_expectation_result;
  begin
    ut3_develop.ut_expectation_processor.clear_expectations();

    -- Get initial pool count (internal, but we can check behavior)
    l_result1 := ut3_develop.ut_expectation_processor.acquire_result(ut3_develop.ut_utils.gc_success, 'Test 1', 'Message 1');
    ut.expect(l_result1.status).to_equal(ut3_develop.ut_utils.gc_success);
    ut.expect(l_result1.description).to_equal('Test 1');
    ut.expect(l_result1.message).to_equal('Message 1');

    -- Acquire another - should create new object since pool was empty
    l_result2 := ut3_develop.ut_expectation_processor.acquire_result(ut3_develop.ut_utils.gc_failure, 'Test 2', 'Message 2');
    ut.expect(l_result2.status).to_equal(ut3_develop.ut_utils.gc_failure);
    ut.expect(l_result2.description).to_equal('Test 2');
    ut.expect(l_result2.message).to_equal('Message 2');

    -- Clear expectations to reset pool index
    ut3_develop.ut_expectation_processor.clear_expectations();

    -- Acquire again - should reuse pooled objects
    l_result1 := ut3_develop.ut_expectation_processor.acquire_result(ut3_develop.ut_utils.gc_success, 'Test 3', 'Message 3');
    ut.expect(l_result1.status).to_equal(ut3_develop.ut_utils.gc_success);
    ut.expect(l_result1.description).to_equal('Test 3');
    ut.expect(l_result1.message).to_equal('Message 3');

    ut3_develop.ut_expectation_processor.clear_expectations();
  end;

  procedure acquire_result_sets_caller_info_flag_correctly is
    l_result_success ut3_develop.ut_expectation_result;
    l_result_failure ut3_develop.ut_expectation_result;
    l_result_failure_no_caller ut3_develop.ut_expectation_result;
  begin
    ut3_develop.ut_expectation_processor.clear_expectations();

    -- Success should not request caller info
    l_result_success := ut3_develop.ut_expectation_processor.acquire_result(
      ut3_develop.ut_utils.gc_success, 'Success', 'Message', true
    );
    ut.expect(l_result_success.caller_info_requested).to_be_false();

    -- Failure with caller info should request caller info
    l_result_failure := ut3_develop.ut_expectation_processor.acquire_result(
      ut3_develop.ut_utils.gc_failure, 'Failure', 'Message', true
    );
    ut.expect(l_result_failure.caller_info_requested).to_be_true();

    -- Failure without caller info should not request caller info
    l_result_failure_no_caller := ut3_develop.ut_expectation_processor.acquire_result(
      ut3_develop.ut_utils.gc_failure, 'Failure', 'Message', false
    );
    ut.expect(l_result_failure_no_caller.caller_info_requested).to_be_false();

    ut3_develop.ut_expectation_processor.clear_expectations();
  end;

  procedure get_caller_info_lazy_loads_on_first_access is
    l_result ut3_develop.ut_expectation_result;
    l_caller_info1 varchar2(32767);
    l_caller_info2 varchar2(32767);
  begin
    ut3_develop.ut_expectation_processor.clear_expectations();

    l_result := ut3_develop.ut_expectation_processor.acquire_result(
      ut3_develop.ut_utils.gc_failure, 'Test Failure', 'Failure message', true
    );

    -- First call should capture caller info
    l_caller_info1 := l_result.get_caller_info();
    ut.expect(l_caller_info1).not_to_be_null();

    -- Second call should return cached value
    l_caller_info2 := l_result.get_caller_info();
    ut.expect(l_caller_info2).to_equal(l_caller_info1);

    -- For success, caller_info_requested is false so get_caller_info returns null
    l_result := ut3_develop.ut_expectation_processor.acquire_result(
      ut3_develop.ut_utils.gc_success, 'Test Success', 'Success message', true
    );
    ut.expect(l_result.get_caller_info()).to_be_null();

    ut3_develop.ut_expectation_processor.clear_expectations();
  end;

  procedure flush_events_fires_batched_events is
    l_result1 ut3_develop.ut_expectation_result;
    l_result2 ut3_develop.ut_expectation_result;
  begin
    ut3_develop.ut_expectation_processor.clear_expectations();

    l_result1 := ut3_develop.ut_expectation_processor.acquire_result(ut3_develop.ut_utils.gc_success, 'Test 1', 'Message 1');
    l_result2 := ut3_develop.ut_expectation_processor.acquire_result(ut3_develop.ut_utils.gc_failure, 'Test 2', 'Message 2');

    ut3_develop.ut_expectation_processor.add_expectation_result(l_result1);
    ut3_develop.ut_expectation_processor.add_expectation_result(l_result2);

    -- Before flush, events should be pending
    -- We can't directly access g_pending_events but we can call flush_events
    ut3_develop.ut_expectation_processor.flush_events();

    -- After flush, calling again should not error
    ut3_develop.ut_expectation_processor.flush_events();

    ut3_develop.ut_expectation_processor.clear_expectations();
  end;

  procedure clear_expectations_resets_pool_index is
    l_result1 ut3_develop.ut_expectation_result;
    l_result2 ut3_develop.ut_expectation_result;
  begin
    ut3_develop.ut_expectation_processor.clear_expectations();

    -- Acquire two results
    l_result1 := ut3_develop.ut_expectation_processor.acquire_result(ut3_develop.ut_utils.gc_success, 'Test 1', 'Message 1');
    l_result2 := ut3_develop.ut_expectation_processor.acquire_result(ut3_develop.ut_utils.gc_failure, 'Test 2', 'Message 2');

    -- Clear should reset pool index to 0
    ut3_develop.ut_expectation_processor.clear_expectations();

    -- Next acquire should reuse the first pooled object
    l_result1 := ut3_develop.ut_expectation_processor.acquire_result(ut3_develop.ut_utils.gc_success, 'Test 3', 'Message 3');
    ut.expect(l_result1.description).to_equal('Test 3');

    ut3_develop.ut_expectation_processor.clear_expectations();
  end;

end;
/
