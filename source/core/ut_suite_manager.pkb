create or replace noneditionable package body ut_suite_manager is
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

  gc_suitpath_error_message constant varchar2(100) := 'Suitepath exceeds 1000 CHAR on: ';
  cursor c_cached_suites_cursor is select * from table(ut_suite_cache_rows());
  type tt_cached_suites         is table of c_cached_suites_cursor%rowtype;
  type t_item_levels is table of ut_suite_items index by binary_integer;
  -- keys (owner:path) of the suites that have a test with a --%testcasesource below them, see get_source_test_suites
  type t_source_test_suites is table of boolean index by varchar2(4000);
  -- the number of test cases (by key owner:path) that the --%testcasesource function of each test returned in a run
  type t_test_case_counts is table of integer index by varchar2(4000);
  ------------------

  procedure validate_paths(a_paths in ut_varchar2_list) is
    l_path varchar2(32767);
  begin
    if a_paths is null or a_paths.count = 0 then
      raise_application_error(ut_utils.gc_path_list_is_empty, 'Path list is empty');
    else
      for i in 1 .. a_paths.count loop
        l_path := a_paths(i);
        if l_path is null or not (
          regexp_like(l_path, '^[[:alnum:]$#_\*]+(\.[[:alnum:]$#_\*]+){0,2}$')
          -- test case numbers start with 1
          or regexp_like(l_path, '^[[:alnum:]$#_\*]+(\.[[:alnum:]$#_\*]+){1,2}\[[1-9][0-9]*\]$')
          or regexp_like(l_path, '^([[:alnum:]$#_]+)?:[[:alnum:]$#_\*]+(\.[[:alnum:]$#_\*]+)*(\[[1-9][0-9]*\])?$')) then
          raise_application_error(ut_utils.gc_invalid_path_format, 'Invalid path format: ' || nvl(l_path, 'NULL'));
        end if;
      end loop;
    end if;
  end;

  function trim_and_lower_paths( a_paths ut_varchar2_list) return ut_varchar2_list is
    l_paths_temp ut_varchar2_list := ut_varchar2_list();
  begin
    l_paths_temp.extend(a_paths.count);
    for i in 1 .. a_paths.count loop
      l_paths_temp(i) := trim(lower(a_paths(i)));
    end loop;
    return l_paths_temp;
  end;

  function resolve_schema_names(a_paths in out nocopy ut_varchar2_list) return ut_varchar2_rows is
    l_schema          varchar2(4000);
    l_object          varchar2(4000);
    l_schema_names    ut_varchar2_rows := ut_varchar2_rows();
    c_current_schema  constant all_tables.owner%type := sys_context('USERENV','CURRENT_SCHEMA');
  begin
    a_paths := set( trim_and_lower_paths( a_paths) );

    validate_paths(a_paths);

    for i in 1 .. a_paths.count loop
      --if path is suite-path
      if regexp_like(a_paths(i), '^([[:alnum:]$#_]+)?:') then
      --get schema name / path
        l_schema := regexp_substr(a_paths(i), '^([[:alnum:]$#_]+)?:',subexpression => 1);
        -- transform ":path1[.path2]" to "schema:path1[.path2]"
        if l_schema is not null then
          l_schema := sys.dbms_assert.schema_name(upper(l_schema));
        else
          a_paths(i)   := c_current_schema || a_paths(i);
          l_schema     := c_current_schema;
        end if;
      else
        -- get schema name / object.[procedure] name
        -- When path is one of: schema or schema.package[.object] or package[.object]
        -- transform it back to schema[.package[.object]]
        -- Object name or procedure is allowed to have filter char
        -- However this is not allowed on schema
        begin
          l_object := regexp_substr(a_paths(i), '^[[:alnum:]$#_\*]+');
          l_schema := sys.dbms_assert.schema_name(upper(l_object));
        exception
          when sys.dbms_assert.invalid_schema_name then
            if l_object like '%*%' or ut_metadata.package_exists_in_cur_schema(upper(l_object)) then
              a_paths(i) := c_current_schema || '.' || a_paths(i);
              l_schema := c_current_schema;
            else
              raise;
            end if;
        end;
      end if;
      if a_paths(i) not like '%:%' and instr(a_paths(i), '[') > 0
        and not regexp_like(a_paths(i), '^[^.]+\.[^.]+\.[^.]+\[[0-9]+\]$') then
        raise_application_error(ut_utils.gc_invalid_path_format, 'Invalid path format: ' || a_paths(i));
      end if;
      l_schema_names.extend;
      l_schema_names(l_schema_names.last) := l_schema;
    end loop;

    return l_schema_names;
  end;

  procedure resolve_schema_names(a_paths in out nocopy ut_varchar2_list) is
    l_schema_names    ut_varchar2_rows;
  begin
    l_schema_names := resolve_schema_names(a_paths);
  end;

  function sort_by_seq_no(
    a_list ut_executables
  ) return ut_executables is
    l_results ut_executables := ut_executables();
  begin
    if a_list is not null then
      l_results.extend(a_list.count);
      for i in 1 .. a_list.count loop
        l_results(a_list(i).seq_no) := a_list(i);
      end loop;
    end if;
    return l_results;
  end;

  procedure reverse_list_order(
    a_list in out nocopy ut_suite_items
  ) is
    l_start_idx pls_integer;
    l_end_idx   pls_integer;
    l_item      ut_suite_item;
  begin
    l_start_idx := a_list.first;
    l_end_idx := a_list.last;
    while l_start_idx < l_end_idx loop
      l_item := a_list(l_start_idx);
      a_list(l_start_idx) := a_list(l_end_idx);
      a_list(l_end_idx) := l_item;
      l_end_idx := a_list.prior(l_end_idx);
      l_start_idx := a_list.next(l_start_idx);
    end loop;
  end;

  function get_logical_suite(
    a_rows tt_cached_suites,
    a_idx pls_integer,
    a_level             pls_integer,
    a_prev_level        pls_integer,
    a_items_at_level    t_item_levels
  ) return ut_suite_item is
    l_result ut_suite_item;
    l_items  ut_suite_items;
  begin
      --the items one level below, collected before the parent (rows are sorted bottom up)
      l_items := case when a_prev_level > a_level then a_items_at_level(a_prev_level) else ut_suite_items() end;
      case a_rows( a_idx ).self_type
        when ut_utils.gc_self_type_suite then
          l_result :=
            ut_suite(
              self_type => a_rows( a_idx ).self_type,
              object_owner => a_rows( a_idx ).object_owner, object_name => lower( a_rows( a_idx ).object_name),
              name => lower( a_rows( a_idx ).name), description => a_rows( a_idx ).description, path => a_rows( a_idx ).path,
              rollback_type => a_rows( a_idx ).rollback_type, disabled_flag => a_rows( a_idx ).disabled_flag, disabled_reason  => a_rows(a_idx).disabled_reason,
              line_no => a_rows( a_idx ).line_no, parse_time => a_rows( a_idx ).parse_time,
              start_time => null, end_time => null, result => null, warnings => a_rows( a_idx ).warnings,
              results_count => ut_results_counter(), transaction_invalidators => ut_varchar2_list(),
              items => l_items,
              before_all_list => sort_by_seq_no( a_rows( a_idx ).before_all_list), after_all_list => sort_by_seq_no(
                a_rows( a_idx ).after_all_list), tags => a_rows(a_idx).tags
            );
        when ut_utils.gc_self_type_suite_context then
          l_result :=
            ut_suite_context(
              self_type => a_rows( a_idx ).self_type,
              object_owner => a_rows( a_idx ).object_owner, object_name => lower( a_rows( a_idx ).object_name),
              name => lower( a_rows( a_idx ).name), description => a_rows( a_idx ).description, path => a_rows( a_idx ).path,
              rollback_type => a_rows( a_idx ).rollback_type, disabled_flag => a_rows( a_idx ).disabled_flag, disabled_reason  => a_rows(a_idx).disabled_reason,
              line_no => a_rows( a_idx ).line_no, parse_time => a_rows( a_idx ).parse_time,
              start_time => null, end_time => null, result => null, warnings => a_rows( a_idx ).warnings,
              results_count => ut_results_counter(), transaction_invalidators => ut_varchar2_list(),
              items => l_items,
              before_all_list => sort_by_seq_no( a_rows( a_idx ).before_all_list), after_all_list => sort_by_seq_no(
                a_rows( a_idx ).after_all_list), tags => a_rows(a_idx).tags
            );
        when ut_utils.gc_self_type_logical_suite then
          l_result :=
            ut_logical_suite(
              self_type => a_rows( a_idx ).self_type,
              object_owner => a_rows( a_idx ).object_owner, object_name => lower( a_rows( a_idx ).object_name),
              name => lower( a_rows( a_idx ).name), description => a_rows( a_idx ).description, path => a_rows( a_idx ).path,
              rollback_type => a_rows( a_idx ).rollback_type, disabled_flag => a_rows( a_idx ).disabled_flag, disabled_reason  => a_rows(a_idx).disabled_reason,
              line_no => a_rows( a_idx ).line_no, parse_time => a_rows( a_idx ).parse_time,
              start_time => null, end_time => null, result => null, warnings => a_rows( a_idx ).warnings,
              results_count => ut_results_counter(), transaction_invalidators => ut_varchar2_list(),
              items => l_items, tags => null
            );
        when ut_utils.gc_self_type_test then
          l_result :=
            ut_test(
              self_type => a_rows(a_idx).self_type,
              object_owner => a_rows(a_idx).object_owner, object_name => lower(a_rows(a_idx).object_name),
              name => lower(a_rows(a_idx).name), description => a_rows(a_idx).description, path => a_rows(a_idx).path,
              rollback_type => a_rows(a_idx).rollback_type, disabled_flag => a_rows(a_idx).disabled_flag, disabled_reason  => a_rows(a_idx).disabled_reason,
              line_no => a_rows(a_idx).line_no, parse_time => a_rows(a_idx).parse_time,
              start_time => null, end_time => null, result => null, warnings => a_rows(a_idx).warnings,
              results_count => ut_results_counter(), transaction_invalidators => ut_varchar2_list(),
              before_each_list => sort_by_seq_no(a_rows(a_idx).before_each_list), before_test_list => sort_by_seq_no(a_rows(a_idx).before_test_list),
              item => a_rows(a_idx).item,
              after_test_list => sort_by_seq_no(a_rows(a_idx).after_test_list), after_each_list => sort_by_seq_no(a_rows(a_idx).after_each_list),
              all_expectations => ut_expectation_results(), failed_expectations => ut_expectation_results(),
              parent_error_stack_trace => null, expected_error_codes => a_rows(a_idx).expected_error_codes,
              tags => a_rows(a_idx).tags
            );
      end case;
    l_result.results_count.warnings_count := l_result.warnings.count;
    return l_result;
  end;
  
  /*
    Builds the suite hierarchy from cache rows sorted bottom-up (see ut_suite_cache_manager.get_suite_rows)
    and propagates the rollback type of top level suites to their items.

    The rows are converted to records with SQL before use. Building ut_test objects from the item attribute
    of ut_suite_cache_row objects directly makes the test execution fail on Oracle 19.20 with
    ORA-00600: [pfrobj.c: invalid RTTI for Object] in ut_executable.do_execute (seen in nested runs, test_ut_test).
  */
  procedure reconstruct_from_cache(
    a_suites            in out nocopy ut_suite_items,
    a_suite_rows        ut_suite_cache_rows
  ) is
    l_items_at_level    t_item_levels;
    l_rows              tt_cached_suites;
    l_level             pls_integer;
    l_prev_level        pls_integer;
    l_idx               integer;
  begin
    select * bulk collect into l_rows from table(a_suite_rows);

    l_idx := l_rows.first;
    while l_idx is not null loop
      l_level := length(l_rows(l_idx).path) - length( replace(l_rows(l_idx).path, '.') ) + 1;
      if l_level > 1 then
        if not l_items_at_level.exists(l_level) then
          l_items_at_level(l_level) := ut_suite_items();
        end if;
        l_items_at_level(l_level).extend;
        pragma inline(get_logical_suite, 'YES');
        l_items_at_level(l_level)(l_items_at_level(l_level).last) := get_logical_suite(l_rows, l_idx, l_level,l_prev_level, l_items_at_level );
      else
        a_suites.extend;
        pragma inline(get_logical_suite, 'YES');
        a_suites(a_suites.last) := get_logical_suite(l_rows, l_idx, l_level,l_prev_level, l_items_at_level );
      end if;
      if l_prev_level > l_level then
        l_items_at_level(l_prev_level).delete;
      end if;
      l_prev_level := l_level;
      l_idx := l_rows.next(l_idx);
    end loop;

    reverse_list_order( a_suites );

    for i in 1 .. a_suites.count loop
      a_suites( i ).set_rollback_type( a_suites( i ).get_rollback_type );
    end loop;
  end reconstruct_from_cache;

  /*
    A user can run all packages of a schema they own, and of any schema with EXECUTE ANY PROCEDURE,
    so the access to those packages does not need checking.
  */
  function can_skip_access_check(a_owner_name varchar2) return boolean is
  begin
    return sys_context( 'userenv', 'current_user' ) = upper(a_owner_name) or ut_metadata.user_has_execute_any_proc();
  end;

  function can_skip_access_check(a_schema_paths ut_path_items) return boolean is
  begin
    for i in 1 .. a_schema_paths.count loop
      if not can_skip_access_check(a_schema_paths(i).schema_name) then
        return false;
      end if;
    end loop;
    return true;
  end;

  procedure raise_path_not_found(a_schema_name varchar2, a_object_name varchar2, a_procedure_name varchar2, a_suite_path varchar2) is
  begin
    if a_suite_path is not null then
      raise_application_error(ut_utils.gc_suite_package_not_found,'No suite packages found for path '||a_schema_name||':'||a_suite_path|| '.');
    elsif a_procedure_name is not null then
      raise_application_error(ut_utils.gc_suite_package_not_found,'Suite test '||a_schema_name||'.'||a_object_name|| '.'||a_procedure_name||' does not exist');
    elsif a_object_name is not null then
      raise_application_error(ut_utils.gc_suite_package_not_found,'Suite package '||a_schema_name||'.'||a_object_name|| ' does not exist');
    end if;
  end;

  /*
    Raises ut_utils.gc_suite_package_not_found for the first path that selects none of the suite rows
    (as returned by ut_suite_cache_manager.get_suite_rows), with the same matching rule:
    the SQL macro ut_suite_cache_macros.match_paths.
  */
  procedure reconcile_paths_and_suites(
    a_schema_paths ut_path_items,
    a_suite_rows   ut_suite_cache_rows
  ) is
  begin
    for i in (
      with
        path_items as (
          select /*+ materialize */ rownum as path_id, sp.schema_name, sp.object_name, sp.procedure_name, sp.suite_path
            from table(a_schema_paths) sp
        ),
        suite_items as (
          select r.id, r.object_owner, r.object_name, r.name, r.path,
                 case when r.item.call_source is not null then 'Y' end as has_test_case_source
            from table(a_suite_rows) r
        )
      select /*+ no_parallel */ p.schema_name, p.object_name, p.procedure_name, p.suite_path
        from path_items p
       where not exists (
               select 1
                 from (&&ut3_owner..ut_suite_cache_macros.match_paths(suite_items, path_items)) m
                where m.path_id = p.path_id
             )
       order by p.path_id
    ) loop
      raise_path_not_found(i.schema_name, i.object_name, i.procedure_name, i.suite_path);
    end loop;
  end;

  function get_cached_suite_data(
    a_schema_paths     ut_path_items,
    a_random_seed      positive,
    a_tags             varchar2 := null
  ) return ut_suite_cache_rows is
    l_suite_rows         ut_suite_cache_rows;
  begin
    l_suite_rows := ut_suite_cache_manager.get_suite_rows(
      a_schema_paths, can_skip_access_check(a_schema_paths), a_tags, a_random_seed
    );
    reconcile_paths_and_suites(a_schema_paths, l_suite_rows);

    return l_suite_rows;
  end;

  procedure build_and_cache_suites(
    a_owner_name        varchar2,
    a_annotated_objects sys_refcursor
  ) is
    l_annotated_objects  ut_annotated_objects;
    l_suite_items        ut_suite_items;
    
    l_bad_suitepath_obj ut_varchar2_list := ut_varchar2_list();   
    ex_string_too_small exception;
    pragma exception_init (ex_string_too_small,-06502);
  begin
    ut_event_manager.trigger_event('build_and_cache_suites - start');
    loop
      fetch a_annotated_objects bulk collect into l_annotated_objects limit 10;

      for i in 1 .. l_annotated_objects.count loop
        begin
          ut_suite_builder.create_suite_item_list( l_annotated_objects( i ), l_suite_items );
        exception
          when ex_string_too_small then
            ut_utils.append_to_list(l_bad_suitepath_obj,a_owner_name||'.'||l_annotated_objects( i ).object_name);
        end;
        ut_suite_cache_manager.save_object_cache(
          a_owner_name,
          l_annotated_objects( i ).object_name,
          l_annotated_objects( i ).parse_time,
          l_suite_items
        );
      end loop;
      exit when a_annotated_objects%notfound;
    end loop;
    close a_annotated_objects;
    
    --Check for any invalid suitepath objects
    if l_bad_suitepath_obj.count > 0 then
      raise_application_error(
        ut_utils.gc_value_too_large,
        ut_utils.to_string(gc_suitpath_error_message||ut_utils.table_to_clob(l_bad_suitepath_obj,','))
      );
    end if;
    ut_event_manager.trigger_event('build_and_cache_suites - end');
  end;

  procedure refresh_cache(
    a_owner_name         varchar2
  ) is
    l_annotations_cursor    sys_refcursor;
    l_suite_cache_time      timestamp;
    l_owner_name            varchar2(128) := upper(a_owner_name);
  begin
    ut_event_manager.trigger_event('refresh_cache - start');
    l_suite_cache_time := ut_suite_cache_manager.get_schema_parse_time(l_owner_name);
    l_annotations_cursor := ut_annotation_manager.get_annotated_objects(
      l_owner_name, 'PACKAGE', l_suite_cache_time
    );

    build_and_cache_suites(l_owner_name, l_annotations_cursor);

    if can_skip_access_check(l_owner_name) or ut_metadata.is_object_visible( 'dba_objects') then
      ut_suite_cache_manager.remove_missing_objs_from_cache( l_owner_name );
    end if;

    ut_event_manager.trigger_event('refresh_cache - end');
  end;

  /*
    Resolves the schema names of the paths, refreshes the suite cache of those schemas
    and returns the paths split into their parts.
  */
  function refresh_cache_for_paths(
    a_paths ut_varchar2_list
  ) return ut_path_items is
    l_paths        ut_varchar2_list := a_paths;
    l_schema_names ut_varchar2_rows;
    l_schema       varchar2(4000);
  begin
    l_schema_names := resolve_schema_names(l_paths);
    l_schema := l_schema_names.first;
    while l_schema is not null loop
      refresh_cache(upper(l_schema_names(l_schema)));
      l_schema := l_schema_names.next(l_schema);
    end loop;
    return ut_suite_cache_manager.get_schema_paths(l_paths);
  end;

  function get_source_test_suite_key(a_item ut_suite_item) return varchar2 is
  begin
    return a_item.object_owner || ':' || a_item.path;
  end;

  /*
    The suites above the tests with a --%testcasesource among the rows: add_source_test_cases goes only into these suites.
  */
  function get_source_test_suites(a_suite_rows ut_suite_cache_rows) return t_source_test_suites is
    l_result t_source_test_suites;
    l_path   varchar2(4000);
    l_key    varchar2(4000);
  begin
    for i in 1 .. a_suite_rows.count loop
      if a_suite_rows(i).item.call_source is not null then
        l_path := a_suite_rows(i).path;
        loop
          l_path := substr(l_path, 1, instr(l_path, '.', -1) - 1);
          l_key := a_suite_rows(i).object_owner || ':' || l_path;
          -- the suites above an added suite are added too
          exit when l_path is null or l_result.exists(l_key);
          l_result(l_key) := true;
        end loop;
      end if;
    end loop;
    return l_result;
  end;

  procedure add_suites_for_paths(
    a_schema_paths       ut_path_items,
    a_suites             in out nocopy ut_suite_items,
    a_random_seed        positive,
    a_tags               varchar2 := null,
    a_source_test_suites out nocopy t_source_test_suites
  ) is
    l_suite_rows ut_suite_cache_rows;
  begin
    l_suite_rows := get_cached_suite_data(
      a_schema_paths,
      a_random_seed,
      a_tags
    );
    a_source_test_suites := get_source_test_suites(l_suite_rows);
    reconstruct_from_cache(
      a_suites,
      l_suite_rows
    );
  end;

  /*
    The numbers of the test cases that the paths select from a test with a --%testcasesource, e.g. "pkg.test[2]",
    of the a_case_count test cases its function returned: all of them when a path selects the test as a whole.
    With a_random_seed, in random order.
    With a_raise_not_existing, a number beyond the test cases raises an error, unless only paths with wildcards
    (e.g. "pkg.test_*[2]") select it: a wildcard can select tests with fewer test cases.
  */
  function get_selected_test_cases(
    a_filters            ut_suite_cache_manager.tt_test_case_filters,
    a_test               ut_test,
    a_case_count         integer,
    a_random_seed        positive := null,
    a_raise_not_existing boolean := true
  ) return ut_integer_list is
    l_result   ut_integer_list := ut_integer_list();
    l_ordered  ut_integer_list;
    l_filtered boolean := false;
  begin
    for i in 1 .. cardinality(a_filters) loop
      if a_filters(i).object_owner = upper(a_test.object_owner) and a_filters(i).path = lower(a_test.path) then
        l_filtered := true;
        if a_filters(i).test_case_no between 1 and a_case_count then
          l_result.extend;
          l_result(l_result.last) := a_filters(i).test_case_no;
        elsif a_filters(i).by_wildcard = 'N' and a_raise_not_existing then
          raise_application_error(
            ut_utils.gc_suite_package_not_found,
            'Suite test ' || upper(a_test.object_owner) || '.' || lower(a_test.object_name) || '.' || lower(a_test.name)
            || '[' || a_filters(i).test_case_no || '] does not exist'
          );
        end if;
      end if;
    end loop;
    if not l_filtered then
      for i in 1 .. a_case_count loop
        l_result.extend;
        l_result(i) := i;
      end loop;
    end if;
    if a_random_seed is not null then
      -- the same order as of the tests of a suite, see ut_suite_cache_manager.get_suite_rows
      select /*+ no_parallel */ s.column_value
        bulk collect into l_ordered
        from table(l_result) s
       order by &&ut3_owner..ut_utils.hash_suite_path(a_test.path || '[' || s.column_value || ']', a_random_seed);
      l_result := l_ordered;
    end if;
    return l_result;
  end;

  /*
    Replaces each test with a --%testcasesource by its test cases, so that all test cases are known before the run starts
    and the run executes the same test cases that ut_runner.get_suites_info lists (#1326).
    The functions are called before any beforeall, so their result doesn't depend on the run.
    A function that fails makes its test error when it runs, not the run.
    Copying suite items is expensive, so only the suites in a_source_test_suites are changed (in place),
    and the items of a suite are rebuilt only when the suite has a test with a --%testcasesource.
  */
  procedure add_source_test_cases(
    a_suite              in out nocopy ut_logical_suite,
    a_filters            ut_suite_cache_manager.tt_test_case_filters,
    a_source_test_suites t_source_test_suites,
    a_random_seed        positive,
    a_test_case_counts   in out nocopy t_test_case_counts
  ) is
    l_items             ut_suite_items := ut_suite_items();
    l_suite             ut_logical_suite;
    l_test              ut_test;
    l_cases             ut_suite_items;
    l_selected          ut_integer_list;
    l_has_source_tests  boolean := false;

    function is_source_test(a_item ut_suite_item) return boolean is
    begin
      return a_item is of (ut_test)
        and treat(a_item as ut_test).item.call_source is not null
        and not a_item.get_disabled_flag();
    end;

    procedure add_item(a_items in out nocopy ut_suite_items, a_item ut_suite_item) is
    begin
      a_items.extend;
      a_items(a_items.last) := a_item;
    end;
  begin
    for i in 1 .. a_suite.items.count loop
      if a_suite.items(i) is of (ut_logical_suite) then
        -- a disabled suite is skipped as a whole, so the functions of its tests aren't called
        if a_source_test_suites.exists(get_source_test_suite_key(a_suite.items(i)))
          and not a_suite.items(i).get_disabled_flag() then
          l_suite := treat(a_suite.items(i) as ut_logical_suite);
          add_source_test_cases(l_suite, a_filters, a_source_test_suites, a_random_seed, a_test_case_counts);
          a_suite.items(i) := l_suite;
        end if;
      elsif is_source_test(a_suite.items(i)) then
        l_has_source_tests := true;
      end if;
    end loop;
    if not l_has_source_tests then
      return;
    end if;

    for i in 1 .. a_suite.items.count loop
      if is_source_test(a_suite.items(i)) then
        l_test := treat(a_suite.items(i) as ut_test);
        l_cases := null;
        begin
          l_cases := l_test.get_source_test_cases();
        exception
          when others then
            l_test.parent_error_stack_trace := 'The --%testcasesource function failed.' || chr(10) || dbms_utility.format_error_stack;
            add_item(l_items, l_test);
        end;
        if l_cases is not null then
          a_test_case_counts(upper(l_test.object_owner) || ':' || lower(l_test.path)) := l_cases.count;
          if l_cases.count = 0 then
            a_suite.put_warning('The --%testcasesource function returned no test cases.', l_test.name, l_test.line_no);
          end if;
          l_selected := get_selected_test_cases(a_filters, l_test, l_cases.count, a_random_seed);
          for j in 1 .. l_cases.count loop
            if not j member of l_selected then
              ut_test_case_values.remove_json(l_cases(j).object_owner, l_cases(j).path);
            end if;
          end loop;
          for j in 1 .. l_selected.count loop
            add_item(l_items, l_cases(l_selected(j)));
          end loop;
        end if;
      else
        add_item(l_items, a_suite.items(i));
      end if;
    end loop;
    a_suite.items := l_items;
  end;

  /*
    Raises ut_utils.gc_suite_package_not_found for a path with wildcards and a test case number, e.g. "pkg.test_*[9]",
    that selects nothing, as reconcile_paths_and_suites does for a path that selects no suite item.
    Such a path selects nothing when it selects only tests with a --%testcasesource and all their functions returned fewer test cases.
    A test without a count counts as selected: its function failed or wasn't called (e.g. the test is disabled), and it is reported.
    So does a test that the tags leave out, as only reconcile_paths_and_suites knows about tags:
    it raises the error for a path that selects no test with the tags.
  */
  procedure raise_if_no_test_case_selected(a_schema_paths ut_path_items, a_test_case_counts t_test_case_counts) is
    l_paths    ut_suite_cache_manager.tt_numbered_wildcard_paths;
    l_key      varchar2(4000);
    l_selected boolean;
    l_has_numbered_wildcard_path boolean := false;
  begin
    -- the query is needed only for such paths, which are rare
    for i in 1 .. a_schema_paths.count loop
      l_has_numbered_wildcard_path := l_has_numbered_wildcard_path
        or instr(a_schema_paths(i).object_name || a_schema_paths(i).procedure_name || a_schema_paths(i).suite_path, '*') > 0
          and coalesce(a_schema_paths(i).procedure_name, a_schema_paths(i).suite_path) like '%]';
    end loop;
    if not l_has_numbered_wildcard_path then
      return;
    end if;
    l_paths := ut_suite_cache_manager.get_numbered_wildcard_paths(a_schema_paths);
    for i in 1 .. l_paths.count loop
      if i = 1 or l_paths(i).path_id != l_paths(i - 1).path_id then
        l_selected := false;
      end if;
      l_key := upper(l_paths(i).object_owner) || ':' || lower(l_paths(i).path);
      l_selected := l_selected or not a_test_case_counts.exists(l_key) or a_test_case_counts(l_key) >= l_paths(i).test_case_no;
      if not l_selected and (i = l_paths.count or l_paths(i + 1).path_id != l_paths(i).path_id) then
        raise_path_not_found(l_paths(i).schema_name, l_paths(i).object_name, l_paths(i).procedure_name, l_paths(i).suite_path);
      end if;
    end loop;
  end;

  procedure rollback_test_case_sources is
    ex_savepoint_not_established exception;
    pragma exception_init(ex_savepoint_not_established, -1086);
  begin
    rollback to savepoint ut_test_case_sources;
  exception
    when ex_savepoint_not_established then
      -- a --%testcasesource function committed; what it committed can't be rolled back
      null;
  end;

  -----------------------------------------------
  -----------------------------------------------
  -------------  Public definitions -------------

  function build_suites_from_annotations(
    a_owner_name        varchar2,
    a_annotated_objects sys_refcursor,
    a_path              varchar2 := null,
    a_object_name       varchar2 := null,
    a_procedure_name    varchar2 := null
  ) return ut_suite_items is
    l_suites             ut_suite_items := ut_suite_items();
    l_schema_paths       ut_path_items;
  begin
    build_and_cache_suites(a_owner_name, a_annotated_objects);
    l_schema_paths := ut_path_items(ut_path_item(a_owner_name,a_object_name,a_procedure_name,a_path));
    reconstruct_from_cache(
      l_suites,
      get_cached_suite_data(
        l_schema_paths,
        null,
        null
      )
    );
    return l_suites;
  end;

  function get_schema_ut_packages(a_schema_names ut_varchar2_rows, a_schema_name_expr varchar2) return ut_object_names is
    l_schema_names ut_varchar2_rows := a_schema_names;
  begin
    if a_schema_name_expr is not null then
      select username
        bulk collect into l_schema_names
        from all_users
       where regexp_like(username,a_schema_name_expr,'i');
    end if;

    for i in 1 .. l_schema_names.count loop
      refresh_cache(l_schema_names(i));
    end loop;

    return ut_suite_cache_manager.get_cached_packages( l_schema_names );
  end;

  function get_schema_names(a_paths ut_varchar2_list) return ut_varchar2_rows is
    l_paths ut_varchar2_list;
  begin
    l_paths := a_paths;
    return resolve_schema_names(l_paths);
  end;

  function configure_execution_by_path(a_paths ut_varchar2_list, a_random_seed positive := null) return ut_suite_items is
    l_suites             ut_suite_items := ut_suite_items();
  begin
    configure_execution_by_path(a_paths, l_suites );
    return l_suites;
  end;

  procedure configure_execution_by_path(
    a_paths       ut_varchar2_list,
    a_suites      out nocopy ut_suite_items,
    a_random_seed positive   := null,
    a_tags        varchar2 := null
  ) is
    l_tags_match   integer;
    l_schema_paths ut_path_items;
    l_filters      ut_suite_cache_manager.tt_test_case_filters;
    l_suite        ut_logical_suite;
    l_source_test_suites t_source_test_suites;
    l_test_case_counts   t_test_case_counts;
  begin
    ut_event_manager.trigger_event('configure_execution_by_path - start');
    --raise an error for an invalid tag expression even when the paths select no tests to evaluate it on
    if a_tags is not null then
      l_tags_match := ut_suite_tag_filter.is_matching(null, a_tags);
    end if;
    a_suites := ut_suite_items();
    l_schema_paths := refresh_cache_for_paths(a_paths);

    add_suites_for_paths(
      l_schema_paths,
      a_suites,
      a_random_seed,
      a_tags,
      l_source_test_suites
    );
    if l_source_test_suites.count > 0 then
      l_filters := ut_suite_cache_manager.get_test_case_filters(l_schema_paths);
      -- a --%testcasesource function must not change data, so that each run gets the same test cases (#1326)
      savepoint ut_test_case_sources;
      begin
        for i in 1 .. a_suites.count loop
          if a_suites(i) is of (ut_logical_suite)
            and l_source_test_suites.exists(get_source_test_suite_key(a_suites(i)))
            and not a_suites(i).get_disabled_flag() then
            l_suite := treat(a_suites(i) as ut_logical_suite);
            add_source_test_cases(l_suite, l_filters, l_source_test_suites, a_random_seed, l_test_case_counts);
            a_suites(i) := l_suite;
          end if;
        end loop;
      exception
        when others then
          rollback_test_case_sources();
          raise;
      end;
      rollback_test_case_sources();
      raise_if_no_test_case_selected(l_schema_paths, l_test_case_counts);
    end if;

    ut_event_manager.trigger_event('configure_execution_by_path - end');
  end configure_execution_by_path;

  function get_suites_info(
    a_paths     ut_varchar2_list
  ) return sys_refcursor is
    l_result             sys_refcursor;
    l_all_suite_info     ut_suite_items_info := ut_suite_items_info();
    l_schema_paths       ut_path_items := refresh_cache_for_paths(a_paths);
    l_rows               ut_suite_cache_rows;
    l_filters            ut_suite_cache_manager.tt_test_case_filters;
    l_test               ut_test;
    l_cases              ut_suite_items;
    l_selected           ut_integer_list;
    type t_keys is table of boolean index by varchar2(4000);
    -- keys (owner:path) of the disabled suites and contexts among the rows
    l_disabled_suites    t_keys;

    -- a test in a disabled suite doesn't call its function, as in a run
    function in_disabled_suite(a_disabled_suites t_keys, a_row ut_suite_cache_row) return boolean is
      l_path varchar2(4000) := a_row.path;
    begin
      loop
        l_path := substr(l_path, 1, instr(l_path, '.', -1) - 1);
        exit when l_path is null;
        if a_disabled_suites.exists(a_row.object_owner || ':' || l_path) then
          return true;
        end if;
      end loop;
      return false;
    end;

    procedure add_info(
      a_suite_info in out nocopy ut_suite_items_info, a_row ut_suite_cache_row, a_name varchar2, a_description varchar2, a_path varchar2
    ) is
    begin
      a_suite_info.extend;
      a_suite_info(a_suite_info.last) := ut_suite_item_info(
        a_row.object_owner, a_row.object_name, a_name, a_description, a_row.self_type, a_row.line_no,
        a_path, a_row.disabled_flag, a_row.disabled_reason, a_row.tags
      );
    end;
  begin
    l_rows := ut_suite_cache_manager.get_suites_info(l_schema_paths, can_skip_access_check(l_schema_paths));
    l_filters := ut_suite_cache_manager.get_test_case_filters(l_schema_paths);
    for i in 1 .. l_rows.count loop
      if l_rows(i).disabled_flag = 1 then
        l_disabled_suites(l_rows(i).object_owner || ':' || l_rows(i).path) := true;
      end if;
    end loop;
    for i in 1 .. l_rows.count loop
      l_cases := null;
      if l_rows(i).item is not null and l_rows(i).disabled_flag = 0 and not in_disabled_suite(l_disabled_suites, l_rows(i)) then
        -- the same test cases as a run, see add_source_test_cases
        l_test := ut_test(l_rows(i).object_owner, l_rows(i).object_name, l_rows(i).name, l_rows(i).line_no);
        l_test.path := l_rows(i).path;
        l_test.description := l_rows(i).description;
        l_test.item.call_source := l_rows(i).item.call_source;
        begin
          l_cases := l_test.get_source_test_cases(a_keep_values => false);
        exception
          when others then
            -- listed as the test that errors when it runs
            null;
        end;
      end if;
      if l_cases is null then
        add_info(l_all_suite_info, l_rows(i), l_rows(i).name, l_rows(i).description, l_rows(i).path);
      else
        -- like for any path that selects nothing, a number beyond the test cases lists nothing
        l_selected := get_selected_test_cases(l_filters, l_test, l_cases.count, a_raise_not_existing => false);
        for j in 1 .. l_selected.count loop
          -- named like the test cases of --%testcase in the cache
          add_info(
            l_all_suite_info, l_rows(i), l_rows(i).name || '[' || l_selected(j) || ']',
            l_cases(l_selected(j)).description, l_cases(l_selected(j)).path
          );
        end loop;
      end if;
    end loop;
    open l_result for
      select /*+ no_parallel */ value(c)
        from table(l_all_suite_info) c
        order by c.object_owner, c.object_name, c.item_line_no, rownum; --rownum: test cases in their order

    return l_result;
  end;

  function suite_item_exists(
    a_owner_name     varchar2, 
    a_package_name   varchar2 := null, 
    a_procedure_name varchar2 := null
  ) return boolean is
    l_count          integer := 1;
    l_item_exists    boolean;
    l_owner_name     varchar2(250) := upper(a_owner_name);
    l_package_name   varchar2(250) := upper(a_package_name);
    l_procedure_name varchar2(250) := upper(a_procedure_name);
  begin

    refresh_cache(l_owner_name);
    l_item_exists := ut_suite_cache_manager.suite_item_exists( l_owner_name, l_package_name, l_procedure_name );
    if not can_skip_access_check( l_owner_name ) and l_package_name is not null then
      select /*+ no_parallel */ count(1)
        into l_count
        from dual c
       where exists
         ( select 1
             from all_objects a
            where a.object_name = l_package_name
              and a.owner       = l_owner_name
              and a.object_type = 'PACKAGE'
         );
    end if;

    return l_count > 0 and l_item_exists;
  end;

end ut_suite_manager;
/
