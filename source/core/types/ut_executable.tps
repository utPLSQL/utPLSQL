create or replace noneditionable type ut_executable under ut_event_item(
  /*
  utPLSQL - Version 3
  Copyright 2016 - 2026 utPLSQL Project

  Licensed under the Apache License, Version 2.0 (the "License").
  You may not use this file except in compliance with the License.
  You may obtain a copy of the License at

      http://www.apache.org/licenses/LICENSE-2.0

  Unless required by applicable law or agreed to in writing, software
  distributed under the License is distributed on an "AS IS" BASIS,
  WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
  See the License for the specific language governing permissions and
  limitations under the License.
  */
  /**
  * The name of the event to be executed before and after the executable is invoked
  */
  executable_type            varchar2(250 char),
  owner_name                 varchar2(250 char),
  object_name                varchar2(250 char),
  procedure_name             varchar2(250 char),
  error_backtrace            varchar2(4000),
  error_stack                varchar2(4000),
  /**
  * 1 when the call raised an exception listed in --%throws,
  * -1 when an error occurred before the call (e.g. test case values that can't be converted), which --%throws doesn't cover
  */
  ignored_exception_detected integer,
  serveroutput               clob,
  /**
  * Used for ordering of executables, as Oracle doesn not guarantee ordering of items in a nested table.
  */
  seq_no                integer,
  /**
  * Arguments passed to the procedure: the JSON array or object of a --%testcase, e.g. ["VIP", 2000]
  */
  call_arguments        varchar2(4000 char),
  /**
  * Function of a --%testcasesource annotation
  */
  call_source           varchar2(4000 char),
  /**
  * Number of the test case (element of the JSON array) the call_source function returned; null for the test that is not yet split
  * into its test cases. The values of the test case are kept in ut_test_case_values.
  */
  call_source_row       integer,
	constructor function ut_executable( self in out nocopy ut_executable, a_owner varchar2, a_package varchar2, a_procedure_name varchar2, a_executable_type varchar2) return self as result,
  member function form_name(a_skip_current_user_schema boolean := false) return varchar2,
  member procedure do_execute(
    self in out nocopy ut_executable,
    a_item in out nocopy ut_suite_item,
    a_ignored_exception_names in ut_varchar2_rows := null,
    a_ignored_exception_numbers in ut_varchar2_rows := null
  ),
  /**
  * executes the defines executable
  * returns true if executed without exceptions
  * returns false if exceptions were raised
  */
  member function do_execute(
    self in out nocopy ut_executable,
    a_item in out nocopy ut_suite_item,
    a_ignored_exception_names in ut_varchar2_rows := null,
    a_ignored_exception_numbers in ut_varchar2_rows :=null
  ) return boolean,
  member function get_error_stack_trace return varchar2
) not final
/
