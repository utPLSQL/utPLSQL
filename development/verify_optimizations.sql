/*
  Verification Tests for Optimizations
  
  This script verifies that all optimizations work correctly
  and don't break existing functionality.
*/

set serveroutput on size unlimited

declare
  l_passed integer := 0;
  l_failed integer := 0;
  
  procedure assert_true(p_condition boolean, p_message varchar2) is
  begin
    if p_condition then
      l_passed := l_passed + 1;
      dbms_output.put_line('  PASS: ' || p_message);
    else
      l_failed := l_failed + 1;
      dbms_output.put_line('  FAIL: ' || p_message);
    end if;
  end;
  
  procedure assert_equal(p_expected anydata, p_actual anydata, p_message varchar2) is
    l_equal boolean;
  begin
    if p_expected is null and p_actual is null then
      l_equal := true;
    elsif p_expected is null or p_actual is null then
      l_equal := false;
    else
      -- Simple comparison for basic types
      l_equal := (p_expected.accessnumber = p_actual.accessnumber); -- placeholder
    end if;
    
    if l_equal then
      l_passed := l_passed + 1;
      dbms_output.put_line('  PASS: ' || p_message);
    else
      l_failed := l_failed + 1;
      dbms_output.put_line('  FAIL: ' || p_message || ' (expected: ' || p_expected.accessnumber || ', actual: ' || p_actual.accessnumber || ')');
    end if;
  end;
  
  procedure assert_equal_str(p_expected varchar2, p_actual varchar2, p_message varchar2) is
  begin
    if p_expected = p_actual then
      l_passed := l_passed + 1;
      dbms_output.put_line('  PASS: ' || p_message);
    else
      l_failed := l_failed + 1;
      dbms_output.put_line('  FAIL: ' || p_message || ' (expected: "' || p_expected || '", actual: "' || p_actual || '")');
    end if;
  end;
  
begin
  dbms_output.put_line('=================================================================');
  dbms_output.put_line('Verification Tests for Expectation Optimizations');
  dbms_output.put_line('=================================================================');
  dbms_output.put_line('');
  
  -- ------------------------------------------------------------
  -- Test 1: Running max status
  -- ------------------------------------------------------------
  dbms_output.put_line('TEST 1: Running Max Status (get_status O(1))');
  dbms_output.put_line('------------------------------------------------');
  
  ut3_develop.ut_expectation_processor.clear_expectations();
  
  -- Initial status should be success (0)
  assert_equal(ut3_develop.ut_utils.gc_success, ut3_develop.ut_expectation_processor.get_status(), 
    'Initial status is success');
  
  -- Add success - should remain success
  ut3_develop.ut_expectation_processor.add_expectation_result(
    ut3_develop.ut_expectation_processor.acquire_result(ut3_develop.ut_utils.gc_success, 'Test 1', 'Msg 1')
  );
  assert_equal(ut3_develop.ut_utils.gc_success, ut3_develop.ut_expectation_processor.get_status(), 
    'Status remains success after success expectation');
  
  -- Add failure - should become failure (1)
  ut3_develop.ut_expectation_processor.add_expectation_result(
    ut3_develop.ut_expectation_processor.acquire_result(ut3_develop.ut_utils.gc_failure, 'Test 2', 'Msg 2')
  );
  assert_equal(ut3_develop.ut_utils.gc_failure, ut3_develop.ut_expectation_processor.get_status(), 
    'Status becomes failure after failure expectation');
  
  -- Add error - should become error (2)
  ut3_develop.ut_expectation_processor.add_expectation_result(
    ut3_develop.ut_expectation_processor.acquire_result(ut3_develop.ut_utils.gc_error, 'Test 3', 'Msg 3')
  );
  assert_equal(ut3_develop.ut_utils.gc_error, ut3_develop.ut_expectation_processor.get_status(), 
    'Status becomes error after error expectation');
  
  -- Clear - should reset to success
  ut3_develop.ut_expectation_processor.clear_expectations();
  assert_equal(ut3_develop.ut_utils.gc_success, ut3_develop.ut_expectation_processor.get_status(), 
    'Status resets to success after clear');
  
  dbms_output.put_line('');
  
  -- ------------------------------------------------------------
  -- Test 2: Lazy caller info
  -- ------------------------------------------------------------
  dbms_output.put_line('TEST 2: Lazy Caller Info (get_caller_info)');
  dbms_output.put_line('-------------------------------------------');
  
  ut3_develop.ut_expectation_processor.clear_expectations();
  
  -- Success with caller_info=true should NOT request caller info
  declare
    l_res ut3_develop.ut_expectation_result := ut3_develop.ut_expectation_processor.acquire_result(
      ut3_develop.ut_utils.gc_success, 'Success', 'Message', true
    );
  begin
    assert_true(not l_res.caller_info_requested, 
      'Success expectation does not request caller info');
    assert_true(l_res.get_caller_info() is null, 
      'get_caller_info returns null for success');
  end;
  
  -- Failure with caller_info=true SHOULD request caller info
  declare
    l_res ut3_develop.ut_expectation_result := ut3_develop.ut_expectation_processor.acquire_result(
      ut3_develop.ut_utils.gc_failure, 'Failure', 'Message', true
    );
    l_caller1 varchar2(32767);
    l_caller2 varchar2(32767);
  begin
    assert_true(l_res.caller_info_requested, 
      'Failure expectation requests caller info');
    assert_true(l_res.caller_info_cache is null, 
      'caller_info_cache is null initially');
    
    l_caller1 := l_res.get_caller_info();
    assert_true(l_caller1 is not null, 
      'First get_caller_info() call returns non-null');
    
    l_caller2 := l_res.get_caller_info();
    assert_true(l_caller2 = l_caller1, 
      'Second get_caller_info() returns cached value');
    
    assert_true(l_res.caller_info_cache = l_caller1, 
      'caller_info_cache is populated after first access');
  end;
  
  -- Failure with caller_info=false should NOT request caller info
  declare
    l_res ut3_develop.ut_expectation_result := ut3_develop.ut_expectation_processor.acquire_result(
      ut3_develop.ut_utils.gc_failure, 'Failure', 'Message', false
    );
  begin
    assert_true(not l_res.caller_info_requested, 
      'Failure with caller_info=false does not request caller info');
    assert_true(l_res.get_caller_info() is null, 
      'get_caller_info returns null when not requested');
  end;
  
  dbms_output.put_line('');
  
  -- ------------------------------------------------------------
  -- Test 3: Object Pooling
  -- ------------------------------------------------------------
  dbms_output.put_line('TEST 3: Object Pooling (acquire_result)');
  dbms_output.put_line('--------------------------------------');
  
  ut3_develop.ut_expectation_processor.clear_expectations();
  
  -- First acquisition creates new object
  declare
    l_res1 ut3_develop.ut_expectation_result := ut3_develop.ut_expectation_processor.acquire_result(
      ut3_develop.ut_utils.gc_success, 'Test 1', 'Message 1'
    );
    l_res2 ut3_develop.ut_expectation_result := ut3_develop.ut_expectation_processor.acquire_result(
      ut3_develop.ut_utils.gc_failure, 'Test 2', 'Message 2'
    );
  begin
    assert_equal_str('Test 1', l_res1.description, 'First acquire sets description');
    assert_equal_str('Test 2', l_res2.description, 'Second acquire sets description');
    assert_equal(ut3_develop.ut_utils.gc_success, l_res1.status, 'First acquire sets status');
    assert_equal(ut3_develop.ut_utils.gc_failure, l_res2.status, 'Second acquire sets status');
  end;
  
  -- Clear and re-acquire should reuse pooled objects
  ut3_develop.ut_expectation_processor.clear_expectations();
  
  declare
    l_res ut3_develop.ut_expectation_result := ut3_develop.ut_expectation_processor.acquire_result(
      ut3_develop.ut_utils.gc_success, 'Test 3', 'Message 3'
    );
  begin
    assert_equal_str('Test 3', l_res.description, 'Reused pooled object gets new description');
    assert_equal(ut3_develop.ut_utils.gc_success, l_res.status, 'Reused pooled object gets new status');
    assert_true(l_res.caller_info_cache is null, 'Reused pooled object has cleared cache');
  end;
  
  dbms_output.put_line('');
  
  -- ------------------------------------------------------------
  -- Test 4: Batch Event Firing
  -- ------------------------------------------------------------
  dbms_output.put_line('TEST 4: Batch Event Firing (flush_events)');
  dbms_output.put_line('------------------------------------------');
  
  ut3_develop.ut_expectation_processor.clear_expectations();
  
  -- Add some expectations
  for i in 1 .. 5 loop
    ut3_develop.ut_expectation_processor.add_expectation_result(
      ut3_develop.ut_expectation_processor.acquire_result(
        ut3_develop.ut_utils.gc_success, 'Test ' || i, 'Message ' || i
      )
    );
  end loop;
  
  -- flush_events should not error
  begin
    ut3_develop.ut_expectation_processor.flush_events();
    l_passed := l_passed + 1;
    dbms_output.put_line('  PASS: flush_events executes without error');
  exception
    when others then
      l_failed := l_failed + 1;
      dbms_output.put_line('  FAIL: flush_events raised ' || sqlerrm);
  end;
  
  -- Second flush should also not error (idempotent)
  begin
    ut3_develop.ut_expectation_processor.flush_events();
    l_passed := l_passed + 1;
    dbms_output.put_line('  PASS: Second flush_events executes without error');
  exception
    when others then
      l_failed := l_failed + 1;
      dbms_output.put_line('  FAIL: Second flush_events raised ' || sqlerrm);
  end;
  
  ut3_develop.ut_expectation_processor.clear_expectations();
  dbms_output.put_line('');
  
  -- ------------------------------------------------------------
  -- Test 5: Integration - Full test cycle
  -- ------------------------------------------------------------
  dbms_output.put_line('TEST 5: Integration - Full Test Cycle');
  dbms_output.put_line('--------------------------------------');
  
  ut3_develop.ut_expectation_processor.clear_expectations();
  
  -- Simulate a test with multiple expectations
  for i in 1 .. 20 loop
    ut3_develop.ut_expectation_processor.add_expectation_result(
      ut3_develop.ut_expectation_processor.acquire_result(
        case when mod(i, 7) = 0 then ut3_develop.ut_utils.gc_failure 
             else ut3_develop.ut_utils.gc_success end,
        'Assertion ' || i,
        'Checking condition ' || i,
        case when mod(i, 7) = 0 then true else false end
      )
    );
  end loop;
  
  -- Check status
  declare
    l_status integer := ut3_develop.ut_expectation_processor.get_status();
  begin
    assert_equal(ut3_develop.ut_utils.gc_failure, l_status, 
      'Final status is failure (some failures added)');
  end;
  
  -- Check failed expectations have caller info accessible
  declare
    l_failed ut3_develop.ut_expectation_results := ut3_develop.ut_expectation_processor.get_failed_expectations();
    l_caller varchar2(32767);
  begin
    assert_true(l_failed.count > 0, 'There are failed expectations');
    
    for i in 1 .. l_failed.count loop
      l_caller := l_failed(i).get_caller_info();
      assert_true(l_caller is not null, 'Failed expectation ' || i || ' has caller info');
    end loop;
  end;
  
  -- Flush events
  begin
    ut3_develop.ut_expectation_processor.flush_events();
    l_passed := l_passed + 1;
    dbms_output.put_line('  PASS: flush_events works in integration test');
  exception
    when others then
      l_failed := l_failed + 1;
      dbms_output.put_line('  FAIL: flush_events raised ' || sqlerrm);
  end;
  
  -- Clear and verify reset
  ut3_develop.ut_expectation_processor.clear_expectations();
  assert_equal(ut3_develop.ut_utils.gc_success, ut3_develop.ut_expectation_processor.get_status(), 
    'Status reset to success after clear');
  
  ut3_develop.ut_expectation_processor.clear_expectations();
  dbms_output.put_line('');
  
  -- ------------------------------------------------------------
  -- Test 6: Constructor backward compatibility
  -- ------------------------------------------------------------
  dbms_output.put_line('TEST 6: Constructor Backward Compatibility');
  dbms_output.put_line('-------------------------------------------');
  
  -- Direct constructor should still work
  declare
    l_res ut3_develop.ut_expectation_result := ut3_develop.ut_expectation_result(
      ut3_develop.ut_utils.gc_failure, 'Direct construct', 'Message', true
    );
  begin
    assert_true(l_res.caller_info_requested, 'Direct constructor sets caller_info_requested');
    assert_true(l_res.get_caller_info() is not null, 'Direct constructor get_caller_info works');
  end;
  
  declare
    l_res ut3_develop.ut_expectation_result := ut3_develop.ut_expectation_result(
      ut3_develop.ut_utils.gc_success, 'Direct construct', 'Message', true
    );
  begin
    assert_true(not l_res.caller_info_requested, 'Direct constructor success does not request caller info');
    assert_true(l_res.get_caller_info() is null, 'Direct constructor success get_caller_info returns null');
  end;
  
  -- With caller_info=false
  declare
    l_res ut3_develop.ut_expectation_result := ut3_develop.ut_expectation_result(
      ut3_develop.ut_utils.gc_failure, 'Direct construct', 'Message', false
    );
  begin
    assert_true(not l_res.caller_info_requested, 'Direct constructor with caller_info=false does not request');
    assert_true(l_res.get_caller_info() is null, 'Direct constructor with caller_info=false returns null');
  end;
  
  dbms_output.put_line('');
  
  -- ------------------------------------------------------------
  -- Summary
  -- ------------------------------------------------------------
  dbms_output.put_line('=================================================================');
  dbms_output.put_line('Verification Summary');
  dbms_output.put_line('=================================================================');
  dbms_output.put_line('Passed: ' || l_passed);
  dbms_output.put_line('Failed: ' || l_failed);
  dbms_output.put_line('Total:  ' || (l_passed + l_failed));
  dbms_output.put_line('=================================================================');
  
  if l_failed > 0 then
    raise_application_error(-20001, l_failed || ' verification tests failed');
  end if;
  
end;
/