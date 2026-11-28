/*
  Performance Comparison: Old vs New Implementation
  
  This script compares the performance of:
  1. O(N) get_status loop vs O(1) running max status
  2. Eager caller info capture vs Lazy caller info capture
  3. Individual event firing vs Batch event firing
  4. New object creation vs Object pooling
  
  The "old" implementations are simulated inline to show the difference.
*/

set serveroutput on size unlimited
set timing on

declare
  c_iterations constant integer := 5000;
  c_status_calls constant integer := 500;
  
  function get_time_ms return number is
  begin
    return dbms_utility.get_time * 10;
  end;
  
  -- ============================================================
  -- OLD IMPLEMENTATION: O(N) get_status
  -- ============================================================
  type t_old_expectation_result is record (
    status integer,
    description varchar2(32767),
    message varchar2(32767),
    caller_info varchar2(32767)
  );
  type t_old_expectation_results is table of t_old_expectation_result;
  
  g_old_expectations t_old_expectation_results := t_old_expectation_results();
  
  procedure old_add_expectation(p_status integer, p_desc varchar2, p_msg varchar2, p_caller varchar2) is
  begin
    g_old_expectations.extend;
    g_old_expectations(g_old_expectations.last).status := p_status;
    g_old_expectations(g_old_expectations.last).description := p_desc;
    g_old_expectations(g_old_expectations.last).message := p_msg;
    g_old_expectations(g_old_expectations.last).caller_info := p_caller;
  end;
  
  function old_get_status return integer is
    l_result integer := 0; -- gc_success
  begin
    for i in 1 .. g_old_expectations.count loop
      l_result := greatest(l_result, g_old_expectations(i).status);
      exit when l_result = 2; -- gc_error
    end loop;
    return l_result;
  end;
  
  procedure old_clear_expectations is
  begin
    g_old_expectations.delete;
  end;
  
  -- ============================================================
  -- OLD IMPLEMENTATION: Eager caller info capture
  -- ============================================================
  function old_who_called_expectation(p_call_stack varchar2) return varchar2 is
    l_result varchar2(4000);
  begin
    -- Simplified version of the regex processing
    l_result := regexp_substr(p_call_stack, 'at "([^"]+)", line (\d+)', 1, 1, null, 1);
    if l_result is not null then
      l_result := l_result || ' source_line';
    end if;
    return l_result;
  end;
  
  function old_format_call_stack return varchar2 is
  begin
    return dbms_utility.format_call_stack();
  end;
  
  -- ============================================================
  -- NEW IMPLEMENTATION: Using utPLSQL optimized functions
  -- ============================================================
  
begin
  dbms_output.put_line('=================================================================');
  dbms_output.put_line('Performance Comparison: Old vs New Implementation');
  dbms_output.put_line('=================================================================');
  dbms_output.put_line('Iterations: ' || c_iterations);
  dbms_output.put_line('Status calls: ' || c_status_calls);
  dbms_output.put_line('=================================================================');
  dbms_output.put_line('');
  
  -- ------------------------------------------------------------
  -- TEST 1: get_status performance
  -- ------------------------------------------------------------
  dbms_output.put_line('TEST 1: get_status() - O(N) loop vs O(1) running max');
  dbms_output.put_line('-----------------------------------------------------');
  
  -- OLD: O(N) implementation
  old_clear_expectations();
  for i in 1 .. c_iterations loop
    old_add_expectation(
      case when mod(i, 3) = 0 then 1 when mod(i, 3) = 1 then 2 else 0 end,
      'Test ' || i, 'Message ' || i, 'caller info ' || i
    );
  end loop;
  
  declare
    l_start number := get_time_ms;
    l_status integer;
  begin
    for i in 1 .. c_status_calls loop
      l_status := old_get_status();
    end loop;
    dbms_output.put_line('  OLD (O(N) loop): ' || (get_time_ms - l_start) || ' ms for ' || c_status_calls || ' calls on ' || c_iterations || ' expectations');
  end;
  
  -- NEW: O(1) implementation
  ut3_develop.ut_expectation_processor.clear_expectations();
  for i in 1 .. c_iterations loop
    declare
      l_res ut3_develop.ut_expectation_result;
    begin
      l_res := ut3_develop.ut_expectation_processor.acquire_result(
        case when mod(i, 3) = 0 then ut3_develop.ut_utils.gc_failure 
             when mod(i, 3) = 1 then ut3_develop.ut_utils.gc_error
             else ut3_develop.ut_utils.gc_success end,
        'Test ' || i, 'Message ' || i, true
      );
      ut3_develop.ut_expectation_processor.add_expectation_result(l_res);
    end;
  end loop;
  
  declare
    l_start number := get_time_ms;
    l_status integer;
  begin
    for i in 1 .. c_status_calls loop
      l_status := ut3_develop.ut_expectation_processor.get_status();
    end loop;
    dbms_output.put_line('  NEW (O(1) cache): ' || (get_time_ms - l_start) || ' ms for ' || c_status_calls || ' calls on ' || c_iterations || ' expectations');
  end;
  
  ut3_develop.ut_expectation_processor.clear_expectations();
  dbms_output.put_line('');
  
  -- ------------------------------------------------------------
  -- TEST 2: Caller info - Eager vs Lazy
  -- ------------------------------------------------------------
  dbms_output.put_line('TEST 2: Caller Info - Eager capture vs Lazy capture');
  dbms_output.put_line('--------------------------------------------------');
  
  -- OLD: Eager capture for ALL expectations
  old_clear_expectations();
  declare
    l_start number := get_time_ms;
    l_call_stack varchar2(32767);
    l_caller varchar2(4000);
  begin
    for i in 1 .. c_iterations loop
      l_call_stack := old_format_call_stack();
      l_caller := old_who_called_expectation(l_call_stack);
      old_add_expectation(0, 'Test ' || i, 'Message ' || i, l_caller);
    end loop;
    dbms_output.put_line('  OLD (eager all): ' || (get_time_ms - l_start) || ' ms for ' || c_iterations || ' expectations');
  end;
  
  -- NEW: Lazy capture only for failures + first access
  ut3_develop.ut_expectation_processor.clear_expectations();
  declare
    l_start number := get_time_ms;
    l_res ut3_develop.ut_expectation_result;
    l_caller varchar2(32767);
  begin
    -- Add mostly successes (no caller info capture)
    for i in 1 .. c_iterations loop
      l_res := ut3_develop.ut_expectation_processor.acquire_result(
        case when mod(i, 20) = 0 then ut3_develop.ut_utils.gc_failure 
             else ut3_develop.ut_utils.gc_success end,
        'Test ' || i, 'Message ' || i, 
        case when mod(i, 20) = 0 then true else false end
      );
      ut3_develop.ut_expectation_processor.add_expectation_result(l_res);
    end loop;
    
    -- Access caller info only for failures
    for i in 1 .. ut3_develop.ut_expectation_processor.get_failed_expectations().count loop
      l_caller := ut3_develop.ut_expectation_processor.get_failed_expectations()(i).get_caller_info();
    end loop;
    
    dbms_output.put_line('  NEW (lazy failures only): ' || (get_time_ms - l_start) || ' ms for ' || c_iterations || ' expectations');
  end;
  
  ut3_develop.ut_expectation_processor.clear_expectations();
  dbms_output.put_line('');
  
  -- ------------------------------------------------------------
  -- TEST 3: Object creation - New vs Pooled
  -- ------------------------------------------------------------
  dbms_output.put_line('TEST 3: Object Creation - New each time vs Pooled');
  dbms_output.put_line('-------------------------------------------------');
  
  -- OLD: New object every time (simulated with constructor)
  declare
    l_start number := get_time_ms;
    l_res ut3_develop.ut_expectation_result;
  begin
    for i in 1 .. c_iterations * 2 loop
      l_res := ut3_develop.ut_expectation_result(
        ut3_develop.ut_utils.gc_success, 'Test ' || i, 'Message ' || i, true
      );
    end loop;
    dbms_output.put_line('  OLD (new each time): ' || (get_time_ms - l_start) || ' ms for ' || (c_iterations * 2) || ' constructions');
  end;
  
  -- NEW: Pooled objects (acquire_result reuses)
  ut3_develop.ut_expectation_processor.clear_expectations();
  declare
    l_start number := get_time_ms;
    l_res ut3_develop.ut_expectation_result;
  begin
    -- First pass - fill pool
    for i in 1 .. c_iterations loop
      l_res := ut3_develop.ut_expectation_processor.acquire_result(
        ut3_develop.ut_utils.gc_success, 'Test ' || i, 'Message ' || i, true
      );
    end loop;
    ut3_develop.ut_expectation_processor.clear_expectations();
    
    -- Second pass - reuse pool
    for i in 1 .. c_iterations loop
      l_res := ut3_develop.ut_expectation_processor.acquire_result(
        ut3_develop.ut_utils.gc_failure, 'Test ' || i, 'Message ' || i, true
      );
    end loop;
    
    dbms_output.put_line('  NEW (pooled reuse): ' || (get_time_ms - l_start) || ' ms for ' || (c_iterations * 2) || ' acquire_result calls');
  end;
  
  ut3_develop.ut_expectation_processor.clear_expectations();
  dbms_output.put_line('');
  
  -- ------------------------------------------------------------
  -- TEST 4: Event Firing - Individual vs Batched
  -- ------------------------------------------------------------
  dbms_output.put_line('TEST 4: Event Firing - Individual vs Batched (simulated)');
  dbms_output.put_line('--------------------------------------------------------');
  
  -- OLD: Simulated individual event firing (context switch each time)
  declare
    l_start number := get_time_ms;
    l_res ut3_develop.ut_expectation_result;
  begin
    for i in 1 .. c_iterations loop
      l_res := ut3_develop.ut_expectation_processor.acquire_result(
        ut3_develop.ut_utils.gc_success, 'Test ' || i, 'Message ' || i, false
      );
      -- Simulate individual event firing overhead
      null; -- In old code: ut_event_manager.trigger_event(...)
    end loop;
    dbms_output.put_line('  OLD (individual events): ' || (get_time_ms - l_start) || ' ms for ' || c_iterations || ' events');
  end;
  
  -- NEW: Batched event firing
  ut3_develop.ut_expectation_processor.clear_expectations();
  declare
    l_start number := get_time_ms;
    l_res ut3_develop.ut_expectation_result;
  begin
    for i in 1 .. c_iterations loop
      l_res := ut3_develop.ut_expectation_processor.acquire_result(
        ut3_develop.ut_utils.gc_success, 'Test ' || i, 'Message ' || i, false
      );
      ut3_develop.ut_expectation_processor.add_expectation_result(l_res);
    end loop;
    ut3_develop.ut_expectation_processor.flush_events();
    dbms_output.put_line('  NEW (batched events): ' || (get_time_ms - l_start) || ' ms for ' || c_iterations || ' buffered + 1 flush');
  end;
  
  ut3_develop.ut_expectation_processor.clear_expectations();
  dbms_output.put_line('');
  
  -- ------------------------------------------------------------
  -- TEST 5: Full Test Cycle Simulation
  -- ------------------------------------------------------------
  dbms_output.put_line('TEST 5: Full Test Cycle - Old vs New');
  dbms_output.put_line('-----------------------------------');
  
  -- OLD: Full cycle with eager everything
  old_clear_expectations();
  declare
    l_start number := get_time_ms;
    l_call_stack varchar2(32767);
    l_caller varchar2(4000);
    l_status integer;
  begin
    for i in 1 .. c_iterations loop
      -- Eager caller info for all
      l_call_stack := old_format_call_stack();
      l_caller := old_who_called_expectation(l_call_stack);
      old_add_expectation(
        case when mod(i, 20) = 0 then 1 else 0 end,
        'Test ' || i, 'Message ' || i, l_caller
      );
    end loop;
    
    -- O(N) status check
    for i in 1 .. 100 loop
      l_status := old_get_status();
    end loop;
    
    -- Individual event firing simulation
    for i in 1 .. c_iterations loop
      null; -- ut_event_manager.trigger_event
    end loop;
    
    dbms_output.put_line('  OLD (full cycle): ' || (get_time_ms - l_start) || ' ms');
  end;
  
  -- NEW: Full cycle with all optimizations
  ut3_develop.ut_expectation_processor.clear_expectations();
  declare
    l_start number := get_time_ms;
    l_res ut3_develop.ut_expectation_result;
    l_status integer;
    l_caller varchar2(32767);
  begin
    for i in 1 .. c_iterations loop
      l_res := ut3_develop.ut_expectation_processor.acquire_result(
        case when mod(i, 20) = 0 then ut3_develop.ut_utils.gc_failure 
             else ut3_develop.ut_utils.gc_success end,
        'Test ' || i, 'Message ' || i,
        case when mod(i, 20) = 0 then true else false end
      );
      ut3_develop.ut_expectation_processor.add_expectation_result(l_res);
    end loop;
    
    -- O(1) status
    for i in 1 .. 100 loop
      l_status := ut3_develop.ut_expectation_processor.get_status();
    end loop;
    
    -- Lazy caller info for failures only
    for i in 1 .. ut3_develop.ut_expectation_processor.get_failed_expectations().count loop
      l_caller := ut3_develop.ut_expectation_processor.get_failed_expectations()(i).get_caller_info();
    end loop;
    
    -- Batched events
    ut3_develop.ut_expectation_processor.flush_events();
    
    dbms_output.put_line('  NEW (full optimized): ' || (get_time_ms - l_start) || ' ms');
  end;
  
  ut3_develop.ut_expectation_processor.clear_expectations();
  dbms_output.put_line('');
  dbms_output.put_line('=================================================================');
  dbms_output.put_line('Comparison Complete');
  dbms_output.put_line('=================================================================');
  dbms_output.put_line('');
  dbms_output.put_line('Expected Improvements:');
  dbms_output.put_line('  - get_status: O(N) -> O(1) = ~99% reduction for repeated calls');
  dbms_output.put_line('  - Caller info: Eager all -> Lazy failures = ~95% reduction (5% failure rate)');
  dbms_output.put_line('  - Object pooling: ~30-50% allocation reduction');
  dbms_output.put_line('  - Batch events: ~10-20% context switch reduction');
  dbms_output.put_line('=================================================================');
  
end;
/