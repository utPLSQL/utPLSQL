create or replace noneditionable package body ut_expectation_processor as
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

  type tt_nls_params is table of nls_session_parameters%rowtype;

  g_session_params tt_nls_params;

  g_expectations_called ut_expectation_results := ut_expectation_results();

  g_warnings ut_varchar2_rows := ut_varchar2_rows();

  g_pending_events ut_expectation_results := ut_expectation_results();

  g_result_pool ut_expectation_results := ut_expectation_results();
  g_pool_index integer := 0;

  g_current_max_status integer := ut_utils.gc_success;

  g_nulls_are_equal boolean_not_null := gc_default_nulls_are_equal;

  g_package_invalidated boolean := false;

  function nulls_are_equal return boolean is
  begin
    return g_nulls_are_equal;
  end;

  procedure nulls_are_equal(a_setting boolean_not_null) is
  begin
    g_nulls_are_equal := a_setting;
  end;

  function get_status return integer is
  begin
    ut_utils.debug_log('ut_expectation_processor.get_status');
    return g_current_max_status;
  end get_status;

  procedure clear_expectations is
  begin
    ut_utils.debug_log('ut_expectation_processor.clear_expectations');
    g_expectations_called.delete;
    g_warnings.delete;
    g_current_max_status := ut_utils.gc_success;
    g_pool_index := 0;
  end;

  procedure flush_events is
  begin
    ut_utils.debug_log('ut_expectation_processor.flush_events: g_pending_events.count='||g_pending_events.count);
    for i in 1 .. g_pending_events.count loop
      ut_event_manager.trigger_event(ut_event_manager.gc_debug, g_pending_events(i));
    end loop;
    g_pending_events.delete;
  end;

  function acquire_result(
    a_status integer,
    a_description varchar2,
    a_message clob,
    a_include_caller_info boolean := true
  ) return ut_expectation_result is
    l_result       ut_expectation_result;
    l_needs_stack  boolean := a_include_caller_info and (a_status = ut_utils.gc_failure);
  begin
    if l_needs_stack then
      -- A failing expectation needs an accurate call stack, so it cannot be taken from the pool.
      -- The stack is captured by the constructor, at the very moment the expectation is raised.
      return new ut_expectation_result(a_status, a_description, a_message, a_include_caller_info);
    end if;
    if g_pool_index < g_result_pool.count then
      g_pool_index := g_pool_index + 1;
      l_result := g_result_pool(g_pool_index);
      l_result.status := a_status;
      l_result.description := a_description;
      l_result.message := a_message;
      l_result.caller_info_requested := 0;
      l_result.caller_info := null;
      l_result.caller_info_stack := null;
      l_result.caller_info_cache := null;
      return l_result;
    else
      l_result := new ut_expectation_result(a_status, a_description, a_message, a_include_caller_info);
      g_result_pool.extend;
      g_result_pool(g_result_pool.last) := l_result;
      return l_result;
    end if;
  end acquire_result;

  function get_all_expectations return ut_expectation_results is
  begin
    ut_utils.debug_log('ut_expectation_processor.get_all_expectations: g_expectations_called.count='||g_expectations_called.count);
    return g_expectations_called;
  end get_all_expectations;

  function get_failed_expectations return ut_expectation_results is
    l_expectations_results ut_expectation_results := ut_expectation_results();
  begin
    ut_utils.debug_log('ut_expectation_processor.get_failed_expectations: g_expectations_called.count='||g_expectations_called.count);
    for i in 1 .. g_expectations_called.count loop
      if g_expectations_called(i).status > ut_utils.gc_success then
        l_expectations_results.extend;
        l_expectations_results(l_expectations_results.last) := g_expectations_called(i);
      end if;
    end loop;
    ut_utils.debug_log('ut_expectation_processor.get_failed_expectations: l_expectations_results.count='||l_expectations_results.count);
    return l_expectations_results;
  end get_failed_expectations;

  procedure add_expectation_result(a_expectation_result ut_expectation_result) is
    l_results      ut_varchar2_list;
    l_caller_info  varchar2(32767);
  begin
    if ut_session_context.is_ut_run then
      g_pending_events.extend;
      g_pending_events(g_pending_events.last) := a_expectation_result;
      g_expectations_called.extend;
      g_expectations_called(g_expectations_called.last) := a_expectation_result;
      g_current_max_status := greatest(g_current_max_status, a_expectation_result.status);
    else
      l_results := a_expectation_result.get_result_lines();
      dbms_output.put_line( upper( ut_utils.test_result_to_char( a_expectation_result.status ) ) || '');
      for i in 1 .. l_results.count loop
        dbms_output.put_line( '  ' || l_results(i) );
      end loop;
      l_caller_info := a_expectation_result.get_caller_info();
      if l_caller_info is not null then
        dbms_output.put_line( ut_utils.indent_lines( l_caller_info, 2, true) );
      end if;
    end if;
  end;

  procedure report_failure(a_message in varchar2) is
  begin
    add_expectation_result(acquire_result(ut_utils.gc_failure, null, a_message));
  end;
  
  function get_session_parameters return tt_nls_params is
    l_session_params tt_nls_params;
  begin
    select /*+ no_parallel */ nsp.parameter, nsp.value
      bulk collect into l_session_params
     from nls_session_parameters nsp
    where parameter
       in ( 'NLS_DATE_FORMAT', 'NLS_TIMESTAMP_FORMAT', 'NLS_TIMESTAMP_TZ_FORMAT')
    order by 1;

    return l_session_params;
  end;

  procedure set_xml_nls_params is
    insuf_privs exception;
    pragma exception_init(insuf_privs, -1031);
  begin
    g_session_params := get_session_parameters();

    begin
      execute immediate q'[alter session set events '19119 trace name context forever, level 0x8']';
    exception
      when insuf_privs then NULL;
    end;

    execute immediate 'alter session set nls_timestamp_format = '''||ut_utils.gc_timestamp_format||'''';
    execute immediate 'alter session set nls_timestamp_tz_format = '''||ut_utils.gc_timestamp_tz_format||'''';
  end;

  procedure reset_nls_params is
    insuf_privs exception;
    pragma exception_init(insuf_privs, -1031);
  begin
    begin
      execute immediate q'[alter session set events '19119 trace name context off']';
    exception
    when insuf_privs then NULL;
    end;

    if g_session_params is not null then
      for i in 1 .. g_session_params.count loop
        execute immediate 'alter session set '||g_session_params(i).parameter||' = '''||g_session_params(i).value||'''';
      end loop;
    end if;

  end;

  function who_called_expectation(a_call_stack varchar2) return varchar2 is
    l_caller_stack_line          varchar2(4000);
    l_call_stack                 varchar2(4000);
    l_line_no                    integer;
    l_owner                      varchar2(1000);
    l_object_name                varchar2(1000);
    l_result                     varchar2(4000);
    -- format_call_stack reports not only package name, but also the procedure name
    function cut_header_and_expectations( a_stack varchar2 ) return varchar2 is
    begin
      return regexp_substr( a_stack, '(.*\.(UT_EQUAL|UT_BE_WITHIN[[:alnum:]$#_]*|UT_EXPECTATION[[:alnum:]$#_]*|UT|UTASSERT2?)(\.[[:alnum:]$#_]+)?\s+)+((.|\s)*)', 1, 1, 'm', 4);
    end;
    function cut_address_columns( a_stack varchar2 ) return varchar2 is
    begin
      return regexp_replace( a_stack, '^(0x)?[[:digit:]abcdef]+\s+', '', 1, 0, 'mi' );
    end;
    function cut_framework_stack( a_stack varchar2 ) return varchar2 is
    begin
      return regexp_replace(
        a_stack,
        '[0-9]+\s+anonymous\s+block\s+[0-9]+\s+package\s+body\s+sys\.dbms_sql(\.execute)?\s+[0-9]+\s+[[:alnum:]_$# ]+\.ut_executable.*',
        '',
        1, 1, 'mni'
        );
    end;
    function format_stack( a_stack varchar2 ) return varchar2 is
    begin
      return regexp_replace(
        a_stack,
        '([0-9]+)\s+(.* )?((anonymous block)|(([[:alnum:]$#_]+\.[[:alnum:]$#_]+(\.([[:alnum:]$#_])+)?)))',
        'at "\3", line \1', 1, 0, 'i'
        );
    end;
  begin
    l_call_stack  := cut_header_and_expectations( a_call_stack );
    l_call_stack  := cut_address_columns( l_call_stack );
    l_call_stack := cut_framework_stack( l_call_stack );
    l_call_stack := format_stack( l_call_stack );
    l_caller_stack_line    := regexp_substr(l_call_stack,'^(.*)');
    if l_caller_stack_line like '%.%' then
      l_line_no          := to_number( regexp_substr( l_caller_stack_line, ', line (\d+)', subexpression => 1 ) );
      l_owner            := regexp_substr( l_caller_stack_line, 'at "([[:alnum:]$#_]+)\.(([[:alnum:]$#_]+)(\.([[:alnum:]$#_]+))?)", line (\d+)', subexpression => 1 );
      l_object_name      := regexp_substr( l_caller_stack_line, 'at "([[:alnum:]$#_]+)\.(([[:alnum:]$#_]+)(\.([[:alnum:]$#_]+))?)", line (\d+)', subexpression => 3 );
      l_result :=
        l_caller_stack_line || ' ' || rtrim(ut_metadata.get_source_definition_line(l_owner, l_object_name, l_line_no),chr(10))
        || replace( l_call_stack, l_caller_stack_line );
    else
      l_result := l_call_stack;
    end if;
    return rtrim(l_result,chr(10));
  end;

  procedure add_warning(a_messsage varchar2) is
  begin
    g_warnings.extend;
    g_warnings(g_warnings.last) := a_messsage;
  end;

  procedure add_depreciation_warning(a_deprecated_syntax varchar2, a_new_syntax varchar2) is
  begin
    add_warning(
      ut_utils.build_depreciation_warning( a_deprecated_syntax, a_new_syntax ) || chr(10)
      || ut_expectation_processor.who_called_expectation(dbms_utility.format_call_stack())
    );
  end;

  function get_warnings return ut_varchar2_rows is
  begin
    return g_warnings;
  end;

  function invalidation_exception_found return boolean is
  begin
    return g_package_invalidated;
  end;

  procedure set_invalidation_exception is
  begin
    g_package_invalidated := true;
  end;

  procedure reset_invalidation_exception is
  begin
    g_package_invalidated := false;
  end;

end;
/
