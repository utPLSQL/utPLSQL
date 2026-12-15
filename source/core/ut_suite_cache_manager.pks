create or replace noneditionable package ut_suite_cache_manager authid current_user is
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
   * Responsible for storing and retrieving suite data from cache
   *
   * The package runs with invoker rights. It accesses the suite cache tables of the framework owner
   * through the code based access control role <framework owner>_cbac_modify_objects_role granted to the package,
   * so all references to framework objects in SQL statements are qualified with the framework owner.
   * The owner is filled in by the SQL*Plus substitution variable ut3_owner when the package body is installed by install.sql.
   */

  /*
  * Saves suite items for individual package in suite cache
  */
  procedure save_object_cache(
    a_object_owner varchar2,
    a_object_name  varchar2,
    a_parse_time   timestamp,
    a_suite_items ut_suite_items
  );

  /*
  * Returns time when schema was last saved in cache
  */
  function get_schema_parse_time(a_schema_name varchar2) return timestamp result_cache;

  /*
  * Removes packages that are no longer annotated from cache
  */
  procedure remove_missing_objs_from_cache(a_schema_name varchar2);

  /*
  * Splits run paths (schema[.package[.procedure]] or schema:suitepath, wildcards allowed) into their parts.
  * Wildcards are resolved by get_suite_rows.
  */
  function get_schema_paths(a_paths in ut_varchar2_list) return ut_path_items;

  /*
  * Retrieves suite items matching the paths from cache, with logical suites added for suitepaths without a package.
  * Returns only items of packages the invoking user can access, unless a_skip_access_check is true.
  * When a_tags is given, returns only items with a test matching the tag expression below them (or being one).
  * The rows are sorted bottom up: children before parents, by line number or, when a_random_seed is given, randomly.
  * Not to be used publicly. Used internally for building suites at runtime and suites info.
  */
  function get_suite_rows(
    a_schema_paths       ut_path_items,
    a_skip_access_check  boolean,
    a_tags               varchar2 := null,
    a_random_seed        positive := null
  ) return ut_suite_cache_rows;

  /*
  * A test case that the paths select from a test with a --%testcasesource, e.g. "pkg.test[2]".
  * by_wildcard is 'Y' when only paths with wildcards (e.g. "pkg.test_*[2]") select it.
  */
  type t_test_case_filter is record (
    object_owner varchar2(250 char),
    path         varchar2(4000 char),
    test_case_no integer,
    by_wildcard  varchar2(1 char)
  );
  type tt_test_case_filters is table of t_test_case_filter;

  /*
  * The test cases that the paths select from tests with a --%testcasesource.
  * A test that a path selects as a whole (e.g. "pkg.test" or "pkg") has no entry, so all its test cases run.
  * Not to be used publicly. Used internally for building suites at runtime.
  */
  function get_test_case_filters(
    a_schema_paths ut_path_items
  ) return tt_test_case_filters;

  /*
  * A test with a --%testcasesource that a path with wildcards and a test case number (e.g. "pkg.test_*[9]") selects,
  * when the path selects no other suite item. Such a path selects nothing when all these tests have fewer test cases.
  */
  type t_numbered_wildcard_path is record (
    path_id        integer,
    schema_name    varchar2(250 char),
    object_name    varchar2(250 char),
    procedure_name varchar2(250 char),
    suite_path     varchar2(4000 char),
    object_owner   varchar2(250 char),
    path           varchar2(4000 char),
    test_case_no   integer
  );
  type tt_numbered_wildcard_paths is table of t_numbered_wildcard_path;

  /*
  * The tests with a --%testcasesource of the paths with wildcards and a test case number that select no other suite item,
  * ordered by path.
  * Not to be used publicly. Used internally for building suites at runtime.
  */
  function get_numbered_wildcard_paths(
    a_schema_paths ut_path_items
  ) return tt_numbered_wildcard_paths;

  /*
  * Retrieves the suite items matching the paths, as get_suite_rows does without tags and without executables.
  * Not to be used publicly. Used internally for ut_runner.get_suites_info.
  */
  function get_suites_info(
    a_schema_paths       ut_path_items,
    a_skip_access_check  boolean
  ) return ut_suite_cache_rows;
  
  /*
  * Retrieves list of cached suite packages.
  * Returned data is not filtered by user access rights.
  * Not to be used publicly. Used internally.
  */
  function get_cached_packages(
    a_schema_names ut_varchar2_rows
  ) return ut_object_names;

  /*
  * Returns true if given suite item exists in cache.
  * Returned data is not filtered by user access rights.
  * Not to be used publicly. Used internally.
  */
  function suite_item_exists(
    a_owner_name     varchar2,
    a_package_name   varchar2,
    a_procedure_name varchar2
  ) return boolean;
 
end ut_suite_cache_manager;
/
