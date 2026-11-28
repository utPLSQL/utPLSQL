create or replace package test_ut_expectation_result is

  --%suite(ut_expectation_result)
  --%suitepath(utplsql.ut3_tester.core.expectations)

  --%beforeall(ut3_tester_helper.main_helper.set_ut_run_context)
  --%afterall(ut3_tester_helper.main_helper.clear_ut_run_context)

  --%context(get_caller_info_lazy_loading)

  --%test(get_caller_info lazy loads for failure and caches result)
  procedure get_caller_info_lazy_loads_for_failure;

  --%test(get_caller_info returns null for success)
  procedure get_caller_info_returns_null_for_success;

  --%test(get_caller_info returns null when caller info not requested)
  procedure get_caller_info_returns_null_when_not_requested;

  --%endcontext

  --%context(caller_info_requested_flag)

  --%test(caller_info_requested flag set correctly based on status and include_caller_info)
  procedure caller_info_requested_flag_set_correctly;

  --%endcontext

  --%context(caller_info_cache_initialization)

  --%test(caller_info_cache is initially null)
  procedure caller_info_cache_initially_null;

  --%endcontext

end;
/