create or replace package body test_ut_expectation_result is

  procedure get_caller_info_lazy_loads_for_failure is
    l_result ut3_develop.ut_expectation_result;
    l_caller_info1 varchar2(32767);
    l_caller_info2 varchar2(32767);
  begin
    -- Test that get_caller_info() works correctly for failure
    l_result := ut3_develop.ut_expectation_result(
      ut3_develop.ut_utils.gc_failure, 
      'Test failure', 
      'Failure message', 
      true
    );
    
    -- First call should capture caller info
    l_caller_info1 := l_result.get_caller_info();
    ut.expect(l_caller_info1).not_to_be_null();
    
    -- Second call should return cached value
    l_caller_info2 := l_result.get_caller_info();
    ut.expect(l_caller_info2).to_equal(l_caller_info1);
  end;

  procedure get_caller_info_returns_null_for_success is
    l_result ut3_develop.ut_expectation_result;
  begin
    -- For success, caller_info_requested is false so get_caller_info returns null
    l_result := ut3_develop.ut_expectation_result(
      ut3_develop.ut_utils.gc_success, 
      'Test Success', 
      'Success message', 
      true
    );
    ut.expect(l_result.get_caller_info()).to_be_null();
  end;

  procedure get_caller_info_returns_null_when_not_requested is
    l_result ut3_develop.ut_expectation_result;
  begin
    -- For failure without caller info, get_caller_info returns null
    l_result := ut3_develop.ut_expectation_result(
      ut3_develop.ut_utils.gc_failure, 
      'Test Failure', 
      'Failure message', 
      false
    );
    ut.expect(l_result.get_caller_info()).to_be_null();
  end;

  procedure caller_info_requested_flag_set_correctly is
    l_result_success ut3_develop.ut_expectation_result;
    l_result_failure ut3_develop.ut_expectation_result;
    l_result_failure_no_caller ut3_develop.ut_expectation_result;
  begin
    -- Success should not request caller info
    l_result_success := ut3_develop.ut_expectation_result(
      ut3_develop.ut_utils.gc_success, 'Success', 'Message', true
    );
    ut.expect(l_result_success.caller_info_requested).to_be_false();

    -- Failure with caller info should request caller info
    l_result_failure := ut3_develop.ut_expectation_result(
      ut3_develop.ut_utils.gc_failure, 'Failure', 'Message', true
    );
    ut.expect(l_result_failure.caller_info_requested).to_be_true();

    -- Failure without caller info should not request caller info
    l_result_failure_no_caller := ut3_develop.ut_expectation_result(
      ut3_develop.ut_utils.gc_failure, 'Failure', 'Message', false
    );
    ut.expect(l_result_failure_no_caller.caller_info_requested).to_be_false();
  end;

  procedure caller_info_cache_initially_null is
    l_result ut3_develop.ut_expectation_result;
  begin
    l_result := ut3_develop.ut_expectation_result(
      ut3_develop.ut_utils.gc_failure, 'Test', 'Message', true
    );
    -- caller_info_cache should be null initially
    ut.expect(l_result.caller_info_cache).to_be_null();
  end;

end;
/