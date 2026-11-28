/*
  Performance Benchmark for utPLSQL Expectation Optimizations
  
  This script benchmarks:
  1. Running max status (O(1) vs O(N))
  2. Lazy caller info capture
  3. Batch event firing
  4. Object pooling
  
  Run this in a database with utPLSQL installed.
*/

set serveroutput on size unlimited
set timing on

declare
  -- Test configuration
  c_iterations constant integer := 10000;  -- Number of expectations per test
  c_test_runs constant integer := 5;       -- Number of test runs to average
  
  -- Timing variables
  l_start_time number;
  l_end_time number;
  l_elapsed_ms number;
  
  -- Result variables
  l_result ut3_develop.ut_expectation_result;
  l_status integer;
  l_caller_info varchar2(32767);
  
  -- Helper to get current time in milliseconds
  function get_time_ms return number is
  begin
    return dbms_utility.get_time * 10;  -- Convert centiseconds to milliseconds
  end;
  
  -- Run a single test scenario
  procedure run_test(p_name varchar2, p_iterations integer, p_test_proc in out nocopy sys_refcursor) is
  begin
    null; -- Placeholder for dynamic test execution
  end;
  
begin
  dbms_output.put_line('=================================================================');
  dbms_output.put_line('utPLSQL Expectation Optimizations Performance Benchmark');
  dbms_output.put_line('=================================================================');
  dbms_output.put_line('Iterations per test: ' || c_iterations);
  dbms_output.put_line('Test runs per scenario: ' || c_test_runs);
  dbms_output.put_line('=================================================================');
  dbms_output.put_line('');
  
  -- Test 1: Running max status (O(1) get_status)
  dbms_output.put_line('TEST 1: Running Max Status (get_status O(1) vs O(N))');
  dbms_output.put_line('---------------------------------------------------');
  
  for run in 1 .. c_test_runs loop
    ut3_develop.ut_expectation_processor.clear_expectations();
    
    l_start_time := get_time_ms;
    
    -- Add many expectations
    for i in 1 .. c_iterations loop
      l_result := ut3_develop.ut_expectation_processor.acquire_result(
        case when mod(i, 3) = 0 then ut3_develop.ut_utils.gc_failure 
             when mod(i, 3) = 1 then ut3_develop.ut_utils.gc_error
             else ut3_develop.ut_utils.gc_success end,
        'Test ' || i,
        'Message ' || i,
        true
      );
      ut3_develop.ut_expectation_processor.add_expectation_result(l_result);
    end loop;
    
    -- Call get_status many times (this is where O(1) vs O(N) matters)
    for i in 1 .. 1000 loop
      l_status := ut3_develop.ut_expectation_processor.get_status();
    end loop;
    
    l_end_time := get_time_ms;
    l_elapsed_ms := l_end_time - l_start_time;
    
    dbms_output.put_line('  Run ' || run || ': ' || l_elapsed_ms || ' ms (get_status called 1000 times after ' || c_iterations || ' expectations)');
  end loop;
  
  ut3_develop.ut_expectation_processor.clear_expectations();
  dbms_output.put_line('');
  
  -- Test 2: Lazy Caller Info - Only capture on failure + first access
  dbms_output.put_line('TEST 2: Lazy Caller Info Capture');
  dbms_output.put_line('-------------------------------');
  
  for run in 1 .. c_test_runs loop
    ut3_develop.ut_expectation_processor.clear_expectations();
    
    l_start_time := get_time_ms;
    
    -- Add many SUCCESS expectations (should NOT capture caller info)
    for i in 1 .. c_iterations loop
      l_result := ut3_develop.ut_expectation_processor.acquire_result(
        ut3_develop.ut_utils.gc_success,
        'Success Test ' || i,
        'Success message ' || i,
        true
      );
      ut3_develop.ut_expectation_processor.add_expectation_result(l_result);
    end loop;
    
    -- Add a few failures
    for i in 1 .. 10 loop
      l_result := ut3_develop.ut_expectation_processor.acquire_result(
        ut3_develop.ut_utils.gc_failure,
        'Failure Test ' || i,
        'Failure message ' || i,
        true
      );
      ut3_develop.ut_expectation_processor.add_expectation_result(l_result);
    end loop;
    
    -- Access caller info for failures only (lazy loading)
    for i in 1 .. 10 loop
      l_caller_info := ut3_develop.ut_expectation_processor.get_failed_expectations()(i).get_caller_info();
    end loop;
    
    l_end_time := get_time_ms;
    l_elapsed_ms := l_end_time - l_start_time;
    
    dbms_output.put_line('  Run ' || run || ': ' || l_elapsed_ms || ' ms (' || c_iterations || ' successes + 10 failures, caller info accessed for failures only)');
  end loop;
  
  ut3_develop.ut_expectation_processor.clear_expectations();
  dbms_output.put_line('');
  
  -- Test 3: Object Pooling - Reuse expectation result objects
  dbms_output.put_line('TEST 3: Object Pooling (acquire_result)');
  dbms_output.put_line('--------------------------------------');
  
  for run in 1 .. c_test_runs loop
    ut3_develop.ut_expectation_processor.clear_expectations();
    
    l_start_time := get_time_ms;
    
    -- First pass - populate pool
    for i in 1 .. c_iterations loop
      l_result := ut3_develop.ut_expectation_processor.acquire_result(
        ut3_develop.ut_utils.gc_success,
        'Test ' || i,
        'Message ' || i,
        true
      );
    end loop;
    
    -- Clear to reset pool index
    ut3_develop.ut_expectation_processor.clear_expectations();
    
    -- Second pass - should reuse pooled objects
    for i in 1 .. c_iterations loop
      l_result := ut3_develop.ut_expectation_processor.acquire_result(
        ut3_develop.ut_utils.gc_failure,
        'Test ' || i,
        'Message ' || i,
        true
      );
    end loop;
    
    l_end_time := get_time_ms;
    l_elapsed_ms := l_end_time - l_start_time;
    
    dbms_output.put_line('  Run ' || run || ': ' || l_elapsed_ms || ' ms (2x ' || c_iterations || ' acquire_result calls with pooling)');
  end loop;
  
  ut3_develop.ut_expectation_processor.clear_expectations();
  dbms_output.put_line('');
  
  -- Test 4: Batch Event Firing - flush_events
  dbms_output.put_line('TEST 4: Batch Event Firing (flush_events)');
  dbms_output.put_line('------------------------------------------');
  
  for run in 1 .. c_test_runs loop
    ut3_develop.ut_expectation_processor.clear_expectations();
    
    l_start_time := get_time_ms;
    
    -- Add many expectations (events are buffered)
    for i in 1 .. c_iterations loop
      l_result := ut3_develop.ut_expectation_processor.acquire_result(
        ut3_develop.ut_utils.gc_success,
        'Test ' || i,
        'Message ' || i,
        true
      );
      ut3_develop.ut_expectation_processor.add_expectation_result(l_result);
    end loop;
    
    -- Flush all events at once
    ut3_develop.ut_expectation_processor.flush_events();
    
    l_end_time := get_time_ms;
    l_elapsed_ms := l_end_time - l_start_time;
    
    dbms_output.put_line('  Run ' || run || ': ' || l_elapsed_ms || ' ms (' || c_iterations || ' buffered events + 1 flush)');
  end loop;
  
  ut3_develop.ut_expectation_processor.clear_expectations();
  dbms_output.put_line('');
  
  -- Test 5: Combined - Real-world simulation
  dbms_output.put_line('TEST 5: Combined Real-World Simulation');
  dbms_output.put_line('---------------------------------------');
  
  for run in 1 .. c_test_runs loop
    ut3_develop.ut_expectation_processor.clear_expectations();
    
    l_start_time := get_time_ms;
    
    -- Simulate a test with many expectations (mostly passing)
    for i in 1 .. c_iterations loop
      l_result := ut3_develop.ut_expectation_processor.acquire_result(
        case when mod(i, 20) = 0 then ut3_develop.ut_utils.gc_failure 
             else ut3_develop.ut_utils.gc_success end,
        'Assertion ' || i,
        'Checking condition ' || i,
        case when mod(i, 20) = 0 then true else false end  -- Only request caller info for failures
      );
      ut3_develop.ut_expectation_processor.add_expectation_result(l_result);
    end loop;
    
    -- Get final status (O(1))
    l_status := ut3_develop.ut_expectation_processor.get_status();
    
    -- Access caller info only for failures
    for i in 1 .. ut3_develop.ut_expectation_processor.get_failed_expectations().count loop
      l_caller_info := ut3_develop.ut_expectation_processor.get_failed_expectations()(i).get_caller_info();
    end loop;
    
    -- Flush events
    ut3_develop.ut_expectation_processor.flush_events();
    
    l_end_time := get_time_ms;
    l_elapsed_ms := l_end_time - l_start_time;
    
    dbms_output.put_line('  Run ' || run || ': ' || l_elapsed_ms || ' ms (full test cycle with ' || c_iterations || ' expectations)');
  end loop;
  
  ut3_develop.ut_expectation_processor.clear_expectations();
  dbms_output.put_line('');
  dbms_output.put_line('=================================================================');
  dbms_output.put_line('Benchmark Complete');
  dbms_output.put_line('=================================================================');
  
end;
/