create or replace package test_ut_test_cases is
  --%suite(test cases: --%testcase and --%testcasesource)
  --%suitepath(utplsql.test_user.api)

  --%beforeall(create_test_case_suites)
  --%afterall(drop_test_case_suites)

  procedure create_test_case_suites;
  procedure drop_test_case_suites;

  --%context(the examples of discussion #1326)

    --%test(Runs test cases given as JSON arrays and objects)
    procedure discount_json_arguments;

    --%test(Runs test cases returned as json_array_t)
    procedure discount_json_source;

    --%test(Gives the same results when NLS settings and session time zone differ)
    procedure discount_independent_of_nls;

  --%endcontext

  --%context(--%testcase)

    --%test(Runs each test case as a separate test, from JSON arrays and objects)
    procedure testcase_runs_each_case;

    --%test(Runs all test cases of a procedure given by path)
    procedure testcase_by_path;

    --%test(Runs a single test case given by path)
    procedure testcase_single_case_by_path;

    --%test(Raises invalid path format when a test case number follows a package name)
    --%throws(ut3_develop.ut_utils.gc_invalid_path_format)
    procedure testcase_number_on_package;

    --%test(Reports each test case under its own name in all reporters)
    procedure testcase_reported_names;

    --%test(Passes JSON strings with quotes, non-ASCII characters and unicode escapes)
    procedure testcase_strings;

    --%test(Uses the default of parameters missing in a JSON object or array)
    procedure testcase_defaults;

    --%test(Converts JSON strings to numbers and numbers to strings)
    procedure testcase_json_conversions;

    --%test(Passes JSON booleans and reports other values for BOOLEAN parameters as errors)
    procedure testcase_json_booleans;

    --%test(Passes object types and collections from JSON, requiring a JSON object or array with all attributes)
    procedure testcase_json_objects;

    --%test(Reports a test case as errored when a parameter type can't be passed from JSON)
    procedure testcase_json_unsupported_type;

    --%test(Reports JSON test cases of overloaded procedures as errored)
    procedure testcase_json_overloaded;

    --%test(Reports a test case that is no JSON array or object as errored)
    procedure testcase_not_json;

    --%test(Ignores values and keys beyond the parameters)
    procedure testcase_extra_values;

    --%test(Runs identical test cases each)
    procedure testcase_duplicates;

    --%test(Appends the values when a placeholder refers to no value)
    procedure testcase_unknown_placeholder;

    --%test(Passes keys and values with quotes and SQL as data, never as code)
    procedure testcase_injection;

    --%test(Reports test cases whose arguments don't fit the parameters as errored and runs the others)
    procedure testcase_arguments_dont_fit;

    --%test(Reports a value that can't be converted as errored, also when --%throws lists its error)
    procedure testcase_conversion_throws;

    --%test(Converts JSON values to BINARY_DOUBLE, NVARCHAR2, PLS_INTEGER and its subtypes, intervals, RAW and CLOB)
    procedure testcase_json_more_types;

    --%test(Names a test case of a test without description by its procedure and values)
    procedure testcase_no_description;

    --%test(Reports test cases of a procedure without parameters as errored)
    procedure testcase_without_parameters;

    --%test(Reports a JSON test case for a PL/SQL record parameter as errored, naming the type)
    procedure testcase_json_record_parameter;

    --%test(Reports JSON test cases for package collections, JSON object types and BLOB as errored, naming the type)
    procedure testcase_json_package_types;

  --%endcontext

  --%context(--%testcasesource returning JSON)

    --%test(Calls the function before beforeall and runs one test case per element)
    procedure source_json_before_beforeall;

    --%test(Calls a function of another package and a function with default arguments)
    procedure source_json_function_reference;

    --%test(Passes JSON built with the PL/SQL JSON API, with sysdate and constants)
    procedure source_json_built;

    --%test(Gives a warning for an empty array, null and json_arrayagg over no rows with nvl)
    procedure source_json_no_test_cases;

    --%test(Reports the test as errored when the function doesn't return a JSON array, and an element that is no array or object as errored test case)
    procedure source_json_invalid_result;

    --%test(Reports the test as errored when the function doesn't exist, fails or returns another type than json_array_t)
    procedure source_function_errors;

    --%test(Doesn't call the function of a disabled test or of a test in a disabled context)
    procedure source_disabled;

    --%test(Reports JSON values that don't fit the parameters as errors of their test case)
    procedure source_json_values_dont_fit;

    --%test(Passes long strings and clobs)
    procedure source_json_long_values;

    --%test(Names a test case of a test without description by its procedure and values)
    procedure source_no_description;

    --%test(Reports JSON test cases of an overloaded procedure as errored)
    procedure source_json_overloaded;

    --%test(Reports test cases of a procedure without parameters as errored)
    procedure source_without_parameters;

    --%test(Rolls back the changes of the function before the run)
    procedure source_changes_rolled_back;

    --%test(Uses one source for tests with different parameters)
    procedure source_shared;

    --%test(Runs single test cases given by path, also with wildcards, and all when the test is also given as a whole)
    procedure source_single_case_by_path;

    --%test(Raises an error for a test case number beyond the test cases the function returned)
    --%throws(ut3_develop.ut_utils.gc_suite_package_not_found)
    procedure source_case_number_too_high;

    --%test(Skips tests with fewer test cases that a wildcard path with a test case number selects)
    procedure source_case_number_by_wildcard;

    --%test(Raises an error for a wildcard path with a test case number beyond the test cases of all tests it selects)
    procedure source_case_number_by_wildcard_too_high;

    --%test(Reports the tests with a failing or disabled function that a wildcard path with a test case number selects)
    procedure source_case_number_by_wildcard_not_called;

    --%test(Raises invalid path format for test case number 0 and numbers with leading zeros)
    procedure case_number_format;

    --%test(Runs the test cases in random order with a random test order seed)
    procedure source_random_order;

    --%test(Passes the values to the parameters a test procedure has at the start of the run)
    --%aftertest(drop_tc_changing)
    procedure parameters_changed_between_runs;
    procedure drop_tc_changing;

    --%test(Raises an error for a test case number of a test without test cases)
    --%throws(ut3_develop.ut_utils.gc_suite_package_not_found)
    procedure source_case_number_on_plain_test;

  --%endcontext

  --%context(options of the test procedure)

    --%test(Runs the beforeeach, beforetest, aftertest and aftereach procedures for each test case)
    procedure options_hooks;

    --%test(Doesn't roll back between test cases with --%rollback(manual))
    procedure options_manual_rollback;

    --%test(Selects all test cases by the tags of the test)
    procedure options_tags;

    --%test(ut_realtime_reporter lists each test case of --%testcasesource before the run)
    procedure options_realtime_reporter;

  --%endcontext

  --%context(ut_runner)

    --%test(get_suites_info lists the test cases of --%testcase and --%testcasesource that a run executes)
    procedure runner_get_suites_info;

    --%test(is_test finds tests with --%testcase and --%testcasesource)
    procedure runner_is_test;

  --%endcontext

  --%context(dates and times)

    --%test(Converts date and time strings independent of NLS settings and session time zone)
    procedure times_json;

    --%test(Converts dates without time)
    procedure times_date_only;

    --%test(Reports date strings in another format as errors of their test case)
    procedure times_invalid_format;

  --%endcontext

end;
/
