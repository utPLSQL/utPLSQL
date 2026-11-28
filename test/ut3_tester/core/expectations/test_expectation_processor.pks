create or replace package test_expectation_processor is

  --%suite(expectation_processor)
  --%suitepath(utplsql.ut3_tester.core.expectations)

  --%beforeall(ut3_tester_helper.main_helper.set_ut_run_context)
  --%afterall(ut3_tester_helper.main_helper.clear_ut_run_context)

  --%context(who_called_expectation_in_test)

  --%test(parses stack trace containing 0x and returns objects and line that called expectation)
  procedure who_called_expectation_0x;

  --%test(parses stack trace and returns objects and line that called expectation)
  procedure who_called_expectation;

  --%test(parses stack trace for Windows DB os - regression for #1000)
  procedure who_call_expectation_win_stack;

  --%endcontext

  --%context(optimization_features)

  --%test(get_status returns running max status in O(1) time)
  procedure get_status_returns_running_max;

  --%test(acquire_result returns pooled objects)
  procedure acquire_result_returns_pooled_object;

  --%test(acquire_result sets caller_info_requested flag correctly)
  procedure acquire_result_sets_caller_info_flag_correctly;

  --%test(get_caller_info lazy loads on first access and caches result)
  procedure get_caller_info_lazy_loads_on_first_access;

  --%test(flush_events fires batched events and clears queue)
  procedure flush_events_fires_batched_events;

  --%test(clear_expectations resets pool index)
  procedure clear_expectations_resets_pool_index;

  --%endcontext

end;
/
