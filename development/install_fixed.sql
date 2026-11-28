/*
  Fixed Installation Script for utPLSQL with Optimizations
  Handles dependency order correctly
*/

-- Step 1: Create user and grant privileges
@@/tmp/utplsql-source/create_utplsql_owner.sql ut3_develop ut3_develop USERS

-- Step 2: Connect as the new user
conn ut3_develop/ut3_develop@FREEPDB1

-- Step 3: Install in dependency order

-- 3.1 Core types (base types first)
@/tmp/utplsql-source/core/types/ut_varchar2_list.tps
@/tmp/utplsql-source/core/types/ut_varchar2_rows.tps
@/tmp/utplsql-source/core/types/ut_integer_list.tps
@/tmp/utplsql-source/core/types/ut_object_name.tps
@/tmp/utplsql-source/core/types/ut_object_names.tps
@/tmp/utplsql-source/core/types/ut_key_value_pair.tps
@/tmp/utplsql-source/core/types/ut_key_value_pairs.tps
@/tmp/utplsql-source/core/types/ut_file_mapping.tps
@/tmp/utplsql-source/core/types/ut_file_mappings.tps
@/tmp/utplsql-source/core/types/ut_path_item.tps
@/tmp/utplsql-source/core/types/ut_path_items.tps
@/tmp/utplsql-source/core/types/ut_suite_cache_row.tps
@/tmp/utplsql-source/core/types/ut_suite_cache_rows.tps
@/tmp/utplsql-source/core/types/ut_coverage_options.tps
@/tmp/utplsql-source/core/types/ut_output_data_row.tps
@/tmp/utplsql-source/core/types/ut_output_data_rows.tps
@/tmp/utplsql-source/core/types/ut_output_buffer_base.tps
@/tmp/utplsql-source/core/types/ut_output_table_buffer.tps
@/tmp/utplsql-source/core/types/ut_output_clob_table_buffer.tps
@/tmp/utplsql-source/core/types/ut_output_bulk_buffer.tps
@/tmp/utplsql-source/core/types/ut_suite_context.tps
@/tmp/utplsql-source/core/types/ut_suite_items.tps
@/tmp/utplsql-source/core/types/ut_suite_item.tps
@/tmp/utplsql-source/core/types/ut_suite.tps
@/tmp/utplsql-source/core/types/ut_logical_suite.tps
@/tmp/utplsql-source/core/types/ut_run_info.tps
@/tmp/utplsql-source/core/types/ut_run.tps
@/tmp/utplsql-source/core/types/ut_reporter_base.tps
@/tmp/utplsql-source/core/types/ut_output_reporter_base.tps
@/tmp/utplsql-source/core/types/ut_console_reporter_base.tps
@/tmp/utplsql-source/core/types/ut_results_counter.tps
@/tmp/utplsql-source/core/types/ut_stack.tps
@/tmp/utplsql-source/core/types/ut_executable.tps
@/tmp/utplsql-source/core/types/ut_executable_test.tps

-- 3.2 Event types (needed by expectation_result)
@/tmp/utplsql-source/core/events/ut_event_item.tps
@/tmp/utplsql-source/core/events/ut_event_listener.tps

-- 3.3 Reporter types (needed by ut_reporters_info)
@/tmp/utplsql-source/core/types/ut_reporter_info.tps
@/tmp/utplsql-source/core/types/ut_reporters_info.tps
@/tmp/utplsql-source/core/types/ut_reporters.tps

-- 3.4 Session context
@/tmp/utplsql-source/core/session_context/ut_session_info.tps
@/tmp/utplsql-source/core/session_context/ut_session_context.pks
@/tmp/utplsql-source/core/session_context/ut_session_context.pkb

-- 3.5 Expectation types (depends on event_item and reporters_info)
@/tmp/utplsql-source/core/types/ut_expectation_result.tps
@/tmp/utplsql-source/core/types/ut_expectation_results.tps

-- 3.6 Annotation types
@/tmp/utplsql-source/core/annotations/ut_annotation.tps
@/tmp/utplsql-source/core/annotations/ut_annotations.tps
@/tmp/utplsql-source/core/annotations/ut_annotated_object.tps
@/tmp/utplsql-source/core/annotations/ut_annotated_objects.tps
@/tmp/utplsql-source/core/annotations/ut_annotation_obj_cache_info.tps
@/tmp/utplsql-source/core/annotations/ut_annotation_objs_cache_info.tps

-- 3.7 Core packages (specs first)
@/tmp/utplsql-source/core/ut_utils.pks
@/tmp/utplsql-source/core/ut_metadata.pks
@/tmp/utplsql-source/core/ut_file_mapper.pks
@/tmp/utplsql-source/core/ut_suite_builder.pks
@/tmp/utplsql-source/core/ut_suite_manager.pks
@/tmp/utplsql-source/core/ut_suite_tag_filter.pks
@/tmp/utplsql-source/core/ut_expectation_processor.pks
@/tmp/utplsql-source/core/annotations/ut_annotation_cache.pks
@/tmp/utplsql-source/core/annotations/ut_annotation_parser.pks
@/tmp/utplsql-source/core/annotations/ut_annotation_manager.pks

-- 3.8 Core package bodies
@/tmp/utplsql-source/core/ut_utils.pkb
@/tmp/utplsql-source/core/ut_metadata.pkb
@/tmp/utplsql-source/core/ut_file_mapper.pkb
@/tmp/utplsql-source/core/ut_suite_builder.pkb
@/tmp/utplsql-source/core/ut_suite_manager.pkb
@/tmp/utplsql-source/core/ut_suite_tag_filter.pkb
@/tmp/utplsql-source/core/ut_expectation_processor.pkb
@/tmp/utplsql-source/core/annotations/ut_annotation_cache.pkb
@/tmp/utplsql-source/core/annotations/ut_annotation_parser.pkb
@/tmp/utplsql-source/core/annotations/ut_annotation_manager.pkb

-- 3.9 Expectation types (bodies)
@/tmp/utplsql-source/core/types/ut_expectation_result.tpb
@/tmp/utplsql-source/core/types/ut_expectation_results.tps

-- 3.10 Other type bodies
@/tmp/utplsql-source/core/types/ut_executable.tpb
@/tmp/utplsql-source/core/types/ut_executable_test.tpb
@/tmp/utplsql-source/core/types/ut_suite.tpb
@/tmp/utplsql-source/core/types/ut_logical_suite.tpb
@/tmp/utplsql-source/core/types/ut_run.tpb
@/tmp/utplsql-source/core/types/ut_suite_item.tpb
@/tmp/utplsql-source/core/types/ut_test.tpb
@/tmp/utplsql-source/core/types/ut_suite_context.tpb
@/tmp/utplsql-source/core/types/ut_stack.tpb
@/tmp/utplsql-source/core/types/ut_results_counter.tpb
@/tmp/utplsql-source/core/types/ut_file_mapping.tpb
@/tmp/utplsql-source/core/types/ut_path_item.tpb
@/tmp/utplsql-source/core/types/ut_object_name.tpb
@/tmp/utplsql-source/core/types/ut_output_reporter_base.tpb
@/tmp/utplsql-source/core/types/ut_console_reporter_base.tpb
@/tmp/utplsql-source/core/types/ut_reporter_base.tpb

-- 3.11 Expectation packages
@/tmp/utplsql-source/expectations/ut_matcher_base.tps
@/tmp/utplsql-source/expectations/ut_matcher_options.tps
@/tmp/utplsql-source/expectations/ut_matcher.tps
@/tmp/utplsql-source/expectations/ut_matcher_options_items.tps
@/tmp/utplsql-source/expectations/ut_comparison_matcher.tps
@/tmp/utplsql-source/expectations/ut_equal.tps
@/tmp/utplsql-source/expectations/ut_be_like.tps
@/tmp/utplsql-source/expectations/ut_be_null.tps
@/tmp/utplsql-source/expectations/ut_be_not_null.tps
@/tmp/utplsql-source/expectations/ut_be_true.tps
@/tmp/utplsql-source/expectations/ut_be_false.tps
@/tmp/utplsql-source/expectations/ut_be_empty.tps
@/tmp/utplsql-source/expectations/ut_have_count.tps
@/tmp/utplsql-source/expectations/ut_be_greater_than.tps
@/tmp/utplsql-source/expectations/ut_be_less_than.tps
@/tmp/utplsql-source/expectations/ut_be_greater_or_equal.tps
@/tmp/utplsql-source/expectations/ut_be_less_or_equal.tps
@/tmp/utplsql-source/expectations/ut_be_between.tps
@/tmp/utplsql-source/expectations/ut_be_within.tps
@/tmp/utplsql-source/expectations/ut_be_within_pct.tps
@/tmp/utplsql-source/expectations/ut_contain.tps
@/tmp/utplsql-source/expectations/ut_match.tps
@/tmp/utplsql-source/expectations/ut_expectation.tps
@/tmp/utplsql-source/expectations/ut_expectation_base.tps
@/tmp/utplsql-source/expectations/ut_expectation_json.tps
@/tmp/utplsql-source/expectations/ut_expectation_compound.tps

@/tmp/utplsql-source/expectations/ut_matcher_base.tpb
@/tmp/utplsql-source/expectations/ut_matcher_options.tpb
@/tmp/utplsql-source/expectations/ut_matcher.tpb
@/tmp/utplsql-source/expectations/ut_matcher_options_items.tpb
@/tmp/utplsql-source/expectations/ut_comparison_matcher.tpb
@/tmp/utplsql-source/expectations/ut_equal.tpb
@/tmp/utplsql-source/expectations/ut_be_like.tpb
@/tmp/utplsql-source/expectations/ut_be_null.tpb
@/tmp/utplsql-source/expectations/ut_be_not_null.tpb
@/tmp/utplsql-source/expectations/ut_be_true.tpb
@/tmp/utplsql-source/expectations/ut_be_false.tpb
@/tmp/utplsql-source/expectations/ut_be_empty.tpb
@/tmp/utplsql-source/expectations/ut_have_count.tpb
@/tmp/utplsql-source/expectations/ut_be_greater_than.tpb
@/tmp/utplsql-source/expectations/ut_be_less_than.tpb
@/tmp/utplsql-source/expectations/ut_be_greater_or_equal.tpb
@/tmp/utplsql-source/expectations/ut_be_less_or_equal.tpb
@/tmp/utplsql-source/expectations/ut_be_between.tpb
@/tmp/utplsql-source/expectations/ut_be_within.tpb
@/tmp/utplsql-source/expectations/ut_be_within_pct.tpb
@/tmp/utplsql-source/expectations/ut_contain.tpb
@/tmp/utplsql-source/expectations/ut_match.tpb
@/tmp/utplsql-source/expectations/ut_expectation.tpb
@/tmp/utplsql-source/expectations/ut_expectation_base.tpb
@/tmp/utplsql-source/expectations/ut_expectation_json.tpb
@/tmp/utplsql-source/expectations/ut_expectation_compound.tpb

-- 3.12 Data values
@/tmp/utplsql-source/expectations/data_values/ut_data_value.tps
@/tmp/utplsql-source/expectations/data_values/ut_data_value_anydata.tps
@/tmp/utplsql-source/expectations/data_values/ut_data_value_boolean.tps
@/tmp/utplsql-source/expectations/data_values/ut_data_value_blob.tps
@/tmp/utplsql-source/expectations/data_values/ut_data_value_clob.tps
@/tmp/utplsql-source/expectations/data_values/ut_data_value_date.tps
@/tmp/utplsql-source/expectations/data_values/ut_data_value_dsinterval.tps
@/tmp/utplsql-source/expectations/data_values/ut_data_value_json.tps
@/tmp/utplsql-source/expectations/data_values/ut_data_value_number.tps
@/tmp/utplsql-source/expectations/data_values/ut_data_value_refcursor.tps
@/tmp/utplsql-source/expectations/data_values/ut_data_value_timestamp.tps
@/tmp/utplsql-source/expectations/data_values/ut_data_value_timestamp_ltz.tps
@/tmp/utplsql-source/expectations/data_values/ut_data_value_timestamp_tz.tps
@/tmp/utplsql-source/expectations/data_values/ut_data_value_varchar2.tps
@/tmp/utplsql-source/expectations/data_values/ut_data_value_xmltype.tps
@/tmp/utplsql-source/expectations/data_values/ut_data_value_yminterval.tps
@/tmp/utplsql-source/expectations/data_values/ut_key_anyval_pair.tps
@/tmp/utplsql-source/expectations/data_values/ut_key_anyval_pairs.tps
@/tmp/utplsql-source/expectations/data_values/ut_json_leaf.tps
@/tmp/utplsql-source/expectations/data_values/ut_json_leaf_tab.tps
@/tmp/utplsql-source/expectations/data_values/ut_json_tree_details.tps
@/tmp/utplsql-source/expectations/data_values/ut_compound_data_value.tps
@/tmp/utplsql-source/expectations/data_values/ut_cursor_column.tps
@/tmp/utplsql-source/expectations/data_values/ut_cursor_column_tab.tps
@/tmp/utplsql-source/expectations/data_values/ut_cursor_details.tps
@/tmp/utplsql-source/expectations/data_values/ut_compound_data_tmp.tps
@/tmp/utplsql-source/expectations/data_values/ut_compound_data_diff_tmp.tps
@/tmp/utplsql-source/expectations/data_values/ut_json_data_tmp.tps
@/tmp/utplsql-source/expectations/data_values/ut_json_data_diff_tmp.tps

-- 3.13 Reporters
@/tmp/utplsql-source/reporters/ut_debug_reporter.tps
@/tmp/utplsql-source/reporters/ut_documentation_reporter.tps
@/tmp/utplsql-source/reporters/ut_realtime_reporter.tps
@/tmp/utplsql-source/reporters/ut_tap_reporter.tps
@/tmp/utplsql-source/reporters/ut_junit_reporter.tps
@/tmp/utplsql-source/reporters/ut_tfs_junit_reporter.tps
@/tmp/utplsql-source/reporters/ut_teamcity_reporter.tps
@/tmp/utplsql-source/reporters/ut_sonar_test_reporter.tps
@/tmp/utplsql-source/reporters/ut_coverage_html_reporter.tps
@/tmp/utplsql-source/reporters/ut_coverage_sonar_reporter.tps
@/tmp/utplsql-source/reporters/ut_coverage_cobertura_reporter.tps
@/tmp/utplsql-source/reporters/ut_xunit_reporter.tps

@/tmp/utplsql-source/reporters/ut_debug_reporter.tpb
@/tmp/utplsql-source/reporters/ut_documentation_reporter.tpb
@/tmp/utplsql-source/reporters/ut_realtime_reporter.tpb
@/tmp/utplsql-source/reporters/ut_tap_reporter.tpb
@/tmp/utplsql-source/reporters/ut_junit_reporter.tpb
@/tmp/utplsql-source/reporters/ut_tfs_junit_reporter.tpb
@/tmp/utplsql-source/reporters/ut_teamcity_reporter.tpb
@/tmp/utplsql-source/reporters/ut_sonar_test_reporter.tpb
@/tmp/utplsql-source/reporters/ut_coverage_html_reporter.tpb
@/tmp/utplsql-source/reporters/ut_coverage_sonar_reporter.tpb
@/tmp/utplsql-source/reporters/ut_coverage_cobertura_reporter.tpb
@/tmp/utplsql-source/reporters/ut_xunit_reporter.tpb

-- 3.14 API packages
@/tmp/utplsql-source/api/ut_runner.pks
@/tmp/utplsql-source/api/ut_run.pks
@/tmp/utplsql-source/api/ut.pks
@/tmp/utplsql-source/api/ut_suite_items_info.tps
@/tmp/utplsql-source/api/ut_suite_item_info.tps
@/tmp/utplsql-source/api/ut_runner.pkb
@/tmp/utplsql-source/api/ut_run.pkb
@/tmp/utplsql-source/api/ut.pkb

-- 3.15 Coverage
@/tmp/utplsql-source/core/coverage/ut_coverage_reporter_base.tps
@/tmp/utplsql-source/core/coverage/ut_coverage_sources_tmp.sql
@/tmp/utplsql-source/core/coverage/ut_coverage_runs.sql
@/tmp/utplsql-source/core/coverage/proftab.sql
@/tmp/utplsql-source/core/coverage/dbms_plssqlcode.sql

-- 3.16 Output buffers
@/tmp/utplsql-source/core/output_buffers/ut_output_buffer_tmp.sql
@/tmp/utplsql-source/core/output_buffers/ut_output_buffer_info_tmp.sql
@/tmp/utplsql-source/core/output_buffers/ut_output_clob_buffer_tmp.sql

-- 3.17 Synonyms and grants
@/tmp/utplsql-source/create_synonyms_and_grants_for_public.sql ut3_develop

EXIT