create or replace noneditionable type ut_expectation_result under ut_event_item(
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

  /*
  * The expectation result status
  */
  status          integer(1),
  /*
  * User description provided with the expectation
  */
  description     varchar2(32767),
  /*
  * Additional information about the expression used by matcher
  * Used for complex matcher: like, between, ut_match etc.
  */
  message         varchar2(32767),
  /*
  * The information about the line of code that invoked the expectation
  */
  caller_info     varchar2(32767),
  /*
  * Flag indicating if caller info was requested and should be captured lazily
  * Using integer(1) instead of boolean for Oracle 19c compatibility (boolean not supported in object type attributes)
  */
  caller_info_requested integer(1),
  /*
  * Raw call stack captured at the moment the expectation was raised.
  * It has to be captured eagerly, because only the stack taken at that moment
  * points to the line of code which invoked the expectation.
  * The stack is parsed into the caller info lazily, on first access.
  */
  caller_info_stack     varchar2(32767),
  /*
  * Cached caller info for lazy loading
  */
  caller_info_cache     varchar2(32767),
  constructor function ut_expectation_result(
    self in out nocopy ut_expectation_result, a_status integer, 
    a_description varchar2, a_message clob, a_include_caller_info boolean := true
  ) return self as result,
  member function get_result_clob(self in ut_expectation_result) return clob,
  member function get_result_lines(self in ut_expectation_result) return ut_varchar2_list,
  member function result return integer,
  member function get_caller_info(self in out nocopy ut_expectation_result) return varchar2
)
not final
/
