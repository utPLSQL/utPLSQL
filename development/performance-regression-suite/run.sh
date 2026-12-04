#!/bin/bash
#
# Performance regression suite for reading suites from the suite cache.
# Usage: development/performance-regression-suite/run.sh <setup|benchmark|run_start [runs]|grant|stats|drop>
#   setup     - (re)creates the user UT3_PERF with generated suite packages and builds their suite cache
#   benchmark - times ut_suite_cache_manager.get_suite_rows for a set of run paths and tag expressions
#   run_start - times ut_suite_manager.configure_execution_by_path for the same cases, [runs] times each (default 5)
#   grant     - grants EXECUTE on the UT3_PERF packages to the framework schema and builds its suite cache
#   stats     - lists the cache reading statements, slowest first (run right after benchmark)
#   drop      - removes UT3_PERF from the cache and drops the user
#
# The framework schema is UT3_DEVELOP from development/env.sh. To benchmark another installation of utPLSQL,
# set FRAMEWORK_SCHEMA and FRAMEWORK_PASSWORD, run grant once, then run_start.
#
# setup and drop drop the user UT3_PERF: run them only against a throwaway database.

set -e

#goto git root directory
git rev-parse && cd "$(git rev-parse --show-toplevel)"

. ./development/env.sh

SUITE_DIR=development/performance-regression-suite
FRAMEWORK_SCHEMA=${FRAMEWORK_SCHEMA:-${UT3_DEVELOP_SCHEMA}}
FRAMEWORK_PASSWORD=${FRAMEWORK_PASSWORD:-${UT3_DEVELOP_SCHEMA_PASSWORD}}
FRAMEWORK_CONNECTION="${FRAMEWORK_SCHEMA}/${FRAMEWORK_PASSWORD}@//${CONNECTION_STR}"

run_sql() {
  local connection=$1
  shift
  "${SQLCLI}" -S -L "${connection}" @"$@"
}

case "$1" in
  setup)
    run_sql "sys/${ORACLE_PWD}@//${CONNECTION_STR} as sysdba" ${SUITE_DIR}/create_perf_user.sql
    run_sql "ut3_perf/ut3@//${CONNECTION_STR}" ${SUITE_DIR}/create_perf_suites.sql ${FRAMEWORK_SCHEMA}
    run_sql "${FRAMEWORK_CONNECTION}" ${SUITE_DIR}/build_suite_cache.sql
    ;;
  benchmark)
    run_sql "${FRAMEWORK_CONNECTION}" ${SUITE_DIR}/benchmark.sql
    ;;
  run_start)
    run_sql "${FRAMEWORK_CONNECTION}" ${SUITE_DIR}/benchmark_run_start.sql ${2:-5}
    ;;
  grant)
    run_sql "ut3_perf/ut3@//${CONNECTION_STR}" ${SUITE_DIR}/grant_perf_suites.sql ${FRAMEWORK_SCHEMA}
    run_sql "${FRAMEWORK_CONNECTION}" ${SUITE_DIR}/build_suite_cache.sql
    ;;
  stats)
    run_sql "sys/${ORACLE_PWD}@//${CONNECTION_STR} as sysdba" ${SUITE_DIR}/statement_stats.sql ${FRAMEWORK_SCHEMA}
    ;;
  drop)
    run_sql "${FRAMEWORK_CONNECTION}" ${SUITE_DIR}/purge_perf_cache.sql
    run_sql "sys/${ORACLE_PWD}@//${CONNECTION_STR} as sysdba" ${SUITE_DIR}/drop_perf_user.sql
    ;;
  *)
    echo "Usage: $0 <setup|benchmark|run_start [runs]|grant|stats|drop>"
    exit 1
    ;;
esac
