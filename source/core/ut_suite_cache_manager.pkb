create or replace noneditionable package body ut_suite_cache_manager is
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
  * Public code
  */

  function get_schema_paths(a_paths in ut_varchar2_list) return ut_path_items is
    c_package_path_regex constant varchar2(100) := '^([[:alnum:]$#_]+)(\.([[:alnum:]$#_\*]+))?(\.([[:alnum:]$#_\*]+(\[[0-9]+\])?))?$';
    l_results            ut_path_items := ut_path_items();
    l_path_item          ut_path_item;
    i                    pls_integer;
  begin
    i := a_paths.first;
    while (i is not null) loop
      l_results.extend;     
      if a_paths(i) like '%:%' then
        l_path_item := ut_path_item(schema_name => upper(regexp_substr(a_paths(i),'^[^.:]+')),
                                    suite_path => ltrim(regexp_substr(a_paths(i),'[.:].*$'),':'));
        l_results(l_results.last) := l_path_item;
      else
        l_path_item := ut_path_item(schema_name => regexp_substr(a_paths(i), c_package_path_regex, subexpression => 1),  
                                    object_name => regexp_substr(a_paths(i), c_package_path_regex, subexpression => 3),
                                    procedure_name => regexp_substr(a_paths(i), c_package_path_regex, subexpression => 5));
        l_results(l_results.last) := l_path_item;
      end if;
      i := a_paths.next(i);
    end loop;
    
    return l_results;
  end;
  
  /*
    Returns ids of the cache rows the paths select (wildcards included, see ut_suite_cache_macros.match_paths)
    and of their parents, only for packages the invoking user can access, unless a_skip_access_check is true.
    The path of a parent is the path of the row without its last element, so the paths of all parents
    are generated from the paths of the selected rows and joined with the cache by equality.
    Two statements, as a SQL macro cannot be used inside a WITH clause (ORA-64630) and generating the paths needs one.
    The second statement adds the selected rows to their parents with a SQL union:
    "multiset union distinct" of two collections takes time growing with the square of their size.
  */
  function get_matched_ids(
    a_schema_paths       ut_path_items,
    a_skip_access_check  boolean
  ) return ut_integer_list is
    l_matched_ids        ut_integer_list;
    l_results            ut_integer_list;
    l_skip_access_check  varchar2(1) := case when a_skip_access_check then 'Y' else 'N' end;
  begin
    --all_objects is used only in the main query: in a WITH clause of a statement with a SQL macro it raises ORA-00942
    with
      path_items as (
        select rownum as path_id, sp.schema_name, sp.object_name, sp.procedure_name, sp.suite_path
          from table(a_schema_paths) sp
      ),
      schema_items as (
        --only scalar columns: a table argument of a SQL macro cannot have collection columns (ORA-62558)
        select /*+ no_parallel */ c.id, c.object_owner, c.object_name, c.name, c.path,
               case when c.item.call_source is not null then 'Y' end as has_test_case_source
          from &&ut3_owner..ut_suite_cache c
         where c.object_owner in (select upper(p.schema_name) from path_items p)
      )
    select /*+ no_parallel */ distinct m.id
      bulk collect into l_matched_ids
      from (&&ut3_owner..ut_suite_cache_macros.match_paths(schema_items, path_items)) m
     where l_skip_access_check = 'Y'
        or exists ( select 1 from all_objects a where a.owner = m.object_owner and a.object_name = m.object_name and a.object_type = 'PACKAGE' );

    with
      parent_paths(object_owner, path) as (
        select /*+ no_parallel */ distinct c.object_owner, substr(c.path, 1, instr(c.path, '.', -1) - 1)
          from &&ut3_owner..ut_suite_cache c
         where c.id in (select m.column_value from table(l_matched_ids) m)
           and instr(c.path, '.') > 0
        union all
        select p.object_owner, substr(p.path, 1, instr(p.path, '.', -1) - 1)
          from parent_paths p
         where instr(p.path, '.') > 0
      )
    select /*+ no_parallel */ m.column_value
      bulk collect into l_results
      from table(l_matched_ids) m
    union
    select r.id
      from &&ut3_owner..ut_suite_cache r
     where (r.object_owner, r.path) in (select p.object_owner, p.path from parent_paths p)
       and ( l_skip_access_check = 'Y'
             or exists ( select 1 from all_objects a where a.owner = r.object_owner and a.object_name = r.object_name and a.object_type = 'PACKAGE' )
           );

    return l_results;
  end;

  /*
    Adds the collections (nested tables) of the cache rows to the rows from select_suite_rows:
    the tags, and with a_with_executables also the warnings, before/after lists and expected error codes.
    The collections are fetched into collection variables and assigned in PL/SQL.
    Fetching objects with collection attributes built in SQL (value(c) or a constructor) is several times slower,
    and slows down further after the first such fetch in a session.
  */
  procedure add_collections(
    a_rows               in out nocopy ut_suite_cache_rows,
    a_with_executables   boolean
  ) is
    type t_positions is table of pls_integer index by varchar2(40);
    type t_varchar2_rows is table of ut_varchar2_rows;
    type t_executables   is table of ut_executables;
    l_positions          t_positions;
    l_ids                ut_integer_list := ut_integer_list();
    l_fetched_ids        ut_integer_list;
    l_tags               t_varchar2_rows;
    l_warnings           t_varchar2_rows;
    l_error_codes        t_varchar2_rows;
    l_before_all         t_executables;
    l_after_all          t_executables;
    l_before_each        t_executables;
    l_before_test        t_executables;
    l_after_each         t_executables;
    l_after_test         t_executables;
    l_position           pls_integer;
  begin
    for i in 1 .. a_rows.count loop
      if a_rows(i).id is not null then
        l_ids.extend;
        l_ids(l_ids.last) := a_rows(i).id;
        l_positions(to_char(a_rows(i).id)) := i;
      end if;
    end loop;

    if a_with_executables then
      select /*+ no_parallel */ c.id, c.tags,
             c.warnings, c.expected_error_codes,
             c.before_all_list, c.after_all_list, c.before_each_list, c.before_test_list, c.after_each_list, c.after_test_list
        bulk collect into l_fetched_ids, l_tags, l_warnings, l_error_codes,
             l_before_all, l_after_all, l_before_each, l_before_test, l_after_each, l_after_test
        from &&ut3_owner..ut_suite_cache c
       where c.id in (select i.column_value from table(l_ids) i);
    else
      select /*+ no_parallel */ c.id, c.tags
        bulk collect into l_fetched_ids, l_tags
        from &&ut3_owner..ut_suite_cache c
       where c.id in (select i.column_value from table(l_ids) i);
    end if;

    for i in 1 .. l_fetched_ids.count loop
      l_position := l_positions(to_char(l_fetched_ids(i)));
      a_rows(l_position).tags := l_tags(i);
      if a_with_executables then
        a_rows(l_position).warnings             := l_warnings(i);
        a_rows(l_position).expected_error_codes := l_error_codes(i);
        a_rows(l_position).before_all_list      := l_before_all(i);
        a_rows(l_position).after_all_list       := l_after_all(i);
        a_rows(l_position).before_each_list     := l_before_each(i);
        a_rows(l_position).before_test_list     := l_before_test(i);
        a_rows(l_position).after_each_list      := l_after_each(i);
        a_rows(l_position).after_test_list      := l_after_test(i);
      end if;
    end loop;
  end;

  function get_test_case_filters(
    a_schema_paths ut_path_items
  ) return tt_test_case_filters is
    l_results tt_test_case_filters;
  begin
    with
      path_items as (
        select rownum as path_id, sp.schema_name, sp.object_name, sp.procedure_name, sp.suite_path,
               case when instr(sp.object_name || sp.procedure_name || sp.suite_path, '*') > 0 then 'Y' else 'N' end as by_wildcard
          from table(a_schema_paths) sp
      ),
      schema_items as (
        select /*+ no_parallel */ c.id, c.object_owner, c.object_name, c.name, c.path,
               case when c.item.call_source is not null then 'Y' end as has_test_case_source
          from &&ut3_owner..ut_suite_cache c
         where c.object_owner in (select upper(p.schema_name) from path_items p)
           and c.item.call_source is not null
      )
    --the selected test case numbers of the tests that no path selects as a whole
    select /*+ no_parallel */ f.object_owner, f.path, f.test_case_no, min(f.by_wildcard)
      bulk collect into l_results
      from (
        select m.object_owner, m.path, m.test_case_no, p.by_wildcard,
               count(case when m.test_case_no is null then 1 end) over (partition by m.object_owner, m.path) as whole_test_paths
          from (&&ut3_owner..ut_suite_cache_macros.match_paths(schema_items, path_items)) m
          join path_items p
            on p.path_id = m.path_id
      ) f
     where f.whole_test_paths = 0
     group by f.object_owner, f.path, f.test_case_no
     order by f.object_owner, f.path, f.test_case_no;
    return l_results;
  end;

  function get_numbered_wildcard_paths(
    a_schema_paths ut_path_items
  ) return tt_numbered_wildcard_paths is
    l_results tt_numbered_wildcard_paths;
  begin
    with
      path_items as (
        select /*+ materialize */ rownum as path_id, sp.schema_name, sp.object_name, sp.procedure_name, sp.suite_path
          from table(a_schema_paths) sp
         where instr(sp.object_name || sp.procedure_name || sp.suite_path, '*') > 0
           and coalesce(sp.procedure_name, sp.suite_path) like '%]'
      ),
      schema_items as (
        select /*+ no_parallel */ c.id, c.object_owner, c.object_name, c.name, c.path,
               case when c.item.call_source is not null then 'Y' end as has_test_case_source
          from &&ut3_owner..ut_suite_cache c
         where c.object_owner in (select upper(p.schema_name) from path_items p)
      )
    select /*+ no_parallel */ p.path_id, p.schema_name, p.object_name, p.procedure_name, p.suite_path,
           m.object_owner, m.path, m.test_case_no
      bulk collect into l_results
      from (
        --test_case_no is null for any row other than a test with a --%testcasesource, e.g. a test case of --%testcase
        select m.path_id, m.object_owner, m.path, m.test_case_no,
               count(case when m.test_case_no is null then 1 end) over (partition by m.path_id) as other_rows
          from (&&ut3_owner..ut_suite_cache_macros.match_paths(schema_items, path_items)) m
      ) m
      join path_items p
        on p.path_id = m.path_id
     where m.other_rows = 0
     order by p.path_id, m.object_owner, m.path;
    return l_results;
  end;

  /*
    Returns suite items for the paths, sorted bottom up, so that reconstruct_from_cache in ut_suite_manager
    can build the suite hierarchy in a single pass. The statement:
    - matched_rows:   the rows from get_matched_ids
    - test_paths:     when tags are given, the path of each test and the paths above it
    - test_tags:      the tags of each test together with the tags of the suites and contexts above it
    - tagged_rows:    without tags, all matched rows; with tags, the tests matching the tag expression and the rows above them
    - logical_suites: suites for the parts of the suitepaths that have no package behind them,
                      or whose package the user can't access (with a warning in that case)
    - ordered:        the hierarchy sorted depth first by schema, then by line number, or by a hash of the path when a_random_seed is given
    The path of the item above a row is the path of the row without its last element, so the paths above a row are generated
    by the recursive test_paths and suite_parents, and all joins on paths are equality joins.
    The tag expression is evaluated per test by ut_suite_tag_filter.is_matching, so the statement is static SQL.
    Without a_with_executables, the rows have no executables (before/after lists, test item), which only a run needs,
    except the test item of tests with a --%testcasesource.
  */
  function select_suite_rows(
    a_schema_paths       ut_path_items,
    a_skip_access_check  boolean,
    a_tags               varchar2,
    a_random_seed        positive,
    a_with_executables   boolean
  ) return ut_suite_cache_rows is
    l_results            ut_suite_cache_rows;
    l_matched_ids        ut_integer_list := get_matched_ids(a_schema_paths, a_skip_access_check);
    l_with_executables   varchar2(1) := case when a_with_executables then 'Y' else 'N' end;
    --an expression of spaces and tabs only is no tag filter
    l_tags               varchar2(32767) := ut_suite_tag_filter.remove_whitespace(a_tags);
  begin
    with
      matched_rows as (
        select /*+ no_parallel */ c.id, c.self_type, c.path, c.object_owner, c.object_name, c.line_no,
               (select listagg(c_tags.column_value, ',') within group (order by c_tags.column_value) from table(c.tags) c_tags) as tags
          from &&ut3_owner..ut_suite_cache c
         where c.id in (select m.column_value from table(l_matched_ids) m)
      ),
      test_paths(id, object_owner, path) as (
        select t.id, t.object_owner, t.path
          from matched_rows t
         where t.self_type = &&ut3_owner..ut_utils.gc_self_type_test
           and l_tags is not null
        union all
        select p.id, p.object_owner, substr(p.path, 1, instr(p.path, '.', -1) - 1)
          from test_paths p
         where instr(p.path, '.') > 0
      ),
      test_tags as (
        --the path of a test is one of its test_paths, so its own tags are included
        select p.id, listagg(distinct r.tags, ',') within group (order by r.tags) as tags
          from test_paths p
          join matched_rows r
            on r.object_owner = p.object_owner
           and r.path = p.path
         group by p.id
      ),
      tagged_rows as (
        select r.*
          from matched_rows r
         where l_tags is null
        union all
        select r.*
          from matched_rows r
         where (r.object_owner, r.path) in (
                 select p.object_owner, p.path
                   from test_paths p
                  where p.id in (
                          select t.id
                            from test_tags t
                           where &&ut3_owner..ut_suite_tag_filter.is_matching(t.tags, l_tags) = 1
                        )
               )
      ),
      suite_parents(object_owner, path) as (
        select distinct s.object_owner, substr(s.path, 1, instr(s.path, '.', -1) - 1)
          from tagged_rows s
         where s.self_type = &&ut3_owner..ut_utils.gc_self_type_suite
           and instr(s.path, '.') > 0
        union all
        select p.object_owner, substr(p.path, 1, instr(p.path, '.', -1) - 1)
          from suite_parents p
         where instr(p.path, '.') > 0
      ),
      logical_suites as (
        select distinct p.path, p.object_owner, upper( substr(p.path, instr( p.path, '.', -1 ) + 1 ) ) as object_name
          from suite_parents p
         where not exists (
                 select 1
                   from tagged_rows s
                  where s.self_type = &&ut3_owner..ut_utils.gc_self_type_suite
                    and s.object_owner = p.object_owner
                    and s.path = p.path
               )
      ),
      all_items as (
        select t.id, t.path, t.object_owner, t.object_name, t.line_no
          from tagged_rows t
        union all
        select null as id, l.path, l.object_owner, l.object_name, null as line_no
          from logical_suites l
      ),
      items_for_sort as (
        select a.id, a.path, substr(a.path,1,instr(a.path,'.',-1,1)-1) as parent_path, a.object_owner, a.object_name,
               case when a_random_seed is null then a.line_no end as line_no,
               case when a_random_seed is not null then &&ut3_owner..ut_utils.hash_suite_path(a.path, a_random_seed) end as random_seed
          from all_items a
      ),
      ordered(id, path, parent_path, object_owner, object_name, line_no, random_seed) as (
        select s.id, s.path, s.parent_path, s.object_owner, s.object_name, s.line_no, s.random_seed
          from items_for_sort s
         where s.parent_path is null
        union all
        select s.id, s.path, s.parent_path, s.object_owner, s.object_name, s.line_no, s.random_seed
          from ordered o
          join items_for_sort s
            on s.parent_path = o.path
           and s.object_owner = o.object_owner
      )
      --object_owner first: a run can span several schemas, so top level items are grouped by schema
      --(below the top level all items of a subtree have the same owner)
      --path: siblings with the same line number (packages, logical suites) keep the order of their paths
      search depth first by object_owner, line_no desc, random_seed desc nulls last, path set order1
    select /*+ no_parallel */
           case
             when o.id is not null then
               --the collections are added by add_collections
               &&ut3_owner..ut_suite_cache_row(
                 c.id, c.self_type, c.path, c.object_owner, c.object_name, c.name,
                 c.line_no, c.parse_time, c.description, c.rollback_type, c.disabled_flag, c.disabled_reason,
                 null,
                 null, null, null, null, null, null,
                 null, null,
                 --the test item of a test with a --%testcasesource, to list its test cases
                 case when l_with_executables = 'Y' or c.item.call_source is not null then c.item end
               )
             else &&ut3_owner..ut_suite_cache_row(
                    null, &&ut3_owner..ut_utils.gc_self_type_logical_suite, o.path, o.object_owner, o.object_name, o.object_name,
                    null, null, null, null, 0, null,
                    case
                      when h.id is null then &&ut3_owner..ut_varchar2_rows()
                      else &&ut3_owner..ut_varchar2_rows(
                             'Suite ' || lower(h.object_owner || '.' || h.object_name)
                             || ' is not run, as it does not exist or you have no EXECUTE privilege on it.'
                             || ' Its beforeall/afterall, rollback setting and tags are not applied to the suites below it.'
                           )
                    end,
                    null, null, null, null, null, null,
                    null, null, null
                  )
           end
      bulk collect into l_results
      from ordered o
      left join &&ut3_owner..ut_suite_cache c
        on c.id = o.id
      --a package suite that get_matched_ids left out as not accessible, replaced by a logical suite
      left join &&ut3_owner..ut_suite_cache h
        on o.id is null
       and h.object_owner = o.object_owner
       and h.path = o.path
       and h.self_type = &&ut3_owner..ut_utils.gc_self_type_suite
     order by o.order1 desc;

    add_collections(l_results, a_with_executables);
    return l_results;
  end;

  function get_suite_rows(
    a_schema_paths       ut_path_items,
    a_skip_access_check  boolean,
    a_tags               varchar2 := null,
    a_random_seed        positive := null
  ) return ut_suite_cache_rows is
  begin
    return select_suite_rows(a_schema_paths, a_skip_access_check, a_tags, a_random_seed, a_with_executables => true);
  end;

  function get_suites_info(
    a_schema_paths       ut_path_items,
    a_skip_access_check  boolean
  ) return ut_suite_cache_rows is
  begin
    return select_suite_rows(a_schema_paths, a_skip_access_check, a_tags => null, a_random_seed => null, a_with_executables => false);
  end;

  function get_schema_parse_time(a_schema_name varchar2) return timestamp result_cache is
    l_cache_parse_time timestamp;
  begin
    select /*+ no_parallel */ min(t.parse_time)
      into l_cache_parse_time
      from &&ut3_owner..ut_suite_cache_schema t
     where object_owner = upper(a_schema_name);
    return l_cache_parse_time;
  end;

  procedure save_object_cache(
    a_object_owner varchar2,
    a_object_name  varchar2,
    a_parse_time   timestamp,
    a_suite_items ut_suite_items
  ) is
    pragma autonomous_transaction;
    l_cached_parse_time timestamp;
    l_object_owner      varchar2(250) := upper(a_object_owner);
    l_object_name       varchar2(250) := upper(a_object_name);
  begin
    if a_suite_items is null or a_suite_items.count = 0 then

      --rows of ut_suite_cache are removed by the "on delete cascade" foreign key
      delete from &&ut3_owner..ut_suite_cache_package t
       where t.object_owner = l_object_owner
         and t.object_name = l_object_name;

    else

      select /*+ no_parallel */ min(parse_time)
        into l_cached_parse_time
        from &&ut3_owner..ut_suite_cache_package t
       where t.object_name = l_object_name
         and t.object_owner = l_object_owner;

      if a_parse_time > l_cached_parse_time or l_cached_parse_time is null then

        update /*+ no_parallel */ &&ut3_owner..ut_suite_cache_schema t
           set t.parse_time = greatest(t.parse_time,a_parse_time)
         where object_owner = l_object_owner;

        if sql%rowcount = 0 then
          insert /*+ no_parallel */ into &&ut3_owner..ut_suite_cache_schema
            (object_owner, parse_time)
          values (l_object_owner, a_parse_time);
        end if;

        update  /*+ no_parallel */ &&ut3_owner..ut_suite_cache_package t
           set t.parse_time = a_parse_time
         where t.object_owner = l_object_owner
           and t.object_name = l_object_name;

        if sql%rowcount = 0 then
          insert /*+ no_parallel */ into &&ut3_owner..ut_suite_cache_package
            (object_owner, object_name, parse_time)
          values (l_object_owner, l_object_name, a_parse_time );
        end if;

        delete from &&ut3_owner..ut_suite_cache t
        where t.object_owner = l_object_owner
          and t.object_name  = l_object_name;

        insert /*+ no_parallel */ into &&ut3_owner..ut_suite_cache t
            (
                id, self_type, path, object_owner, object_name, name,
                line_no, parse_time, description,
                rollback_type, disabled_flag,disabled_reason, warnings,
                before_all_list, after_all_list,
                before_each_list, after_each_list,
                before_test_list, after_test_list,
                expected_error_codes, tags,
                item
            )
          with suites as (
               select treat(value(x) as &&ut3_owner..ut_suite) i
                 from table(a_suite_items) x
                where x.self_type in ( &&ut3_owner..ut_utils.gc_self_type_suite, &&ut3_owner..ut_utils.gc_self_type_suite_context ) )
          select /*+ no_parallel */ &&ut3_owner..ut_suite_cache_seq.nextval, s.i.self_type as self_type, s.i.path as path,
                 upper(s.i.object_owner) as object_owner, upper(s.i.object_name) as object_name, upper(s.i.name) as name,
                 s.i.line_no as line_no, s.i.parse_time as parse_time, s.i.description as description,
                 s.i.rollback_type as rollback_type, s.i.disabled_flag as disabled_flag,s.i.disabled_reason as disabled_reason, s.i.warnings as warnings,
                 s.i.before_all_list as before_all_list, s.i.after_all_list as after_all_list,
                 null before_each_list, null after_each_list,
                 null before_test_list, null after_test_list,
                 null expected_error_codes, s.i.tags tags,
                 null item
          from suites s;

        insert /*+ no_parallel */ into &&ut3_owner..ut_suite_cache t
          (
            id, self_type, path, object_owner, object_name, name,
            line_no, parse_time, description,
            rollback_type, disabled_flag,disabled_reason, warnings,
            before_all_list, after_all_list,
            before_each_list, after_each_list,
            before_test_list, after_test_list,
            expected_error_codes, tags,
            item
          )
          with tests as (
               select treat(value(x) as &&ut3_owner..ut_test) t
                 from table ( a_suite_items ) x
                where x.self_type = &&ut3_owner..ut_utils.gc_self_type_test )
        select /*+ no_parallel */ &&ut3_owner..ut_suite_cache_seq.nextval, s.t.self_type as self_type, s.t.path as path,
               upper(s.t.object_owner) as object_owner, upper(s.t.object_name) as object_name, upper(s.t.name) as name,
               s.t.line_no as line_no, s.t.parse_time as parse_time, s.t.description as description,
               s.t.rollback_type as rollback_type, s.t.disabled_flag as disabled_flag, s.t.disabled_reason as disabled_reason, s.t.warnings as warnings,
               null before_all_list, null after_all_list,
               s.t.before_each_list as before_each_list, s.t.after_each_list as after_each_list,
               s.t.before_test_list as before_test_list, s.t.after_test_list as after_test_list,
               s.t.expected_error_codes as expected_error_codes, s.t.tags as test_tags,
               s.t.item as item
          from tests s;

      end if;
    end if;
    commit;
  end;

  procedure remove_missing_objs_from_cache(a_schema_name varchar2) is
    pragma autonomous_transaction;
  begin
    --rows of ut_suite_cache are removed by the "on delete cascade" foreign key
    delete /*+ no_parallel */ from &&ut3_owner..ut_suite_cache_package i
     where i.object_owner = a_schema_name
       and not exists (
             select 1
               from (&&ut3_owner..ut_annotation_cache_macros.get_cached_objects(a_schema_name, 'PACKAGE')) o
              where o.object_name = i.object_name
           );

    commit;
  end;

  function get_cached_packages(
    a_schema_names ut_varchar2_rows
  ) return ut_object_names is
    l_results ut_object_names;
  begin
    select /*+ no_parallel */ &&ut3_owner..ut_object_name( c.object_owner, c.object_name )
      bulk collect into l_results
      from &&ut3_owner..ut_suite_cache_package c
      join table ( a_schema_names ) s
        on c.object_owner = upper(s.column_value);
    return l_results;
  end;

  function suite_item_exists(
    a_owner_name     varchar2,
    a_package_name   varchar2,
    a_procedure_name varchar2
  ) return boolean is
    l_count integer;
  begin
    if a_procedure_name is not null then
      select /*+ no_parallel */ count( 1 ) into l_count from dual
       where exists(
               select 1
                 from &&ut3_owner..ut_suite_cache c
                where c.object_owner = a_owner_name
                  and c.object_name = a_package_name
                  and ( c.name = a_procedure_name or substr(c.name, 1, length(a_procedure_name) + 1) = a_procedure_name || '[' )
               );
    elsif a_package_name is not null then
      select /*+ no_parallel */ count( 1 ) into l_count from dual
       where exists(
               select 1
                 from &&ut3_owner..ut_suite_cache c
                where c.object_owner = a_owner_name
                  and c.object_name = a_package_name
               );
    else
      select /*+ no_parallel */ count( 1 ) into l_count from dual
       where exists(
               select 1
                 from &&ut3_owner..ut_suite_cache c
                where c.object_owner = a_owner_name
               );
    end if;

    return l_count > 0;
  end;

end;
/
