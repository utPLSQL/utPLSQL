#!/bin/bash
#
# Performance regression suite for reading suites from the suite cache.
# Usage: development/performance-regression-suite/run.sh <setup|benchmark|stats|drop>
#   setup     - (re)creates the user UT3_PERF with generated suite packages and builds their suite cache
#   benchmark - times ut_suite_cache_manager.get_suite_rows for a set of run paths and tag expressions
#   stats     - lists the cache reading statements, slowest first (run right after benchmark)
#   drop      - removes UT3_PERF from the cache and drops the user
#
# setup and drop drop the user UT3_PERF: run them only against a throwaway database.

set -e

#goto git root directory
git rev-parse && cd "$(git rev-parse --show-toplevel)"

. ./development/env.sh

SUITE_DIR=development/performance-regression-suite

run_sql() {
  local connection=$1
  shift
  "${SQLCLI}" -S -L "${connection}" @"$@"
}

case "$1" in
  setup)
    run_sql "sys/${ORACLE_PWD}@//${CONNECTION_STR} as sysdba" ${SUITE_DIR}/create_perf_user.sql
    run_sql "ut3_perf/ut3@//${CONNECTION_STR}" ${SUITE_DIR}/create_perf_suites.sql ${UT3_DEVELOP_SCHEMA}
    run_sql "${UT3_DEVELOP_SCHEMA}/${UT3_DEVELOP_SCHEMA_PASSWORD}@//${CONNECTION_STR}" ${SUITE_DIR}/build_suite_cache.sql
    ;;
  benchmark)
    run_sql "${UT3_DEVELOP_SCHEMA}/${UT3_DEVELOP_SCHEMA_PASSWORD}@//${CONNECTION_STR}" ${SUITE_DIR}/benchmark.sql
    ;;
  stats)
    run_sql "sys/${ORACLE_PWD}@//${CONNECTION_STR} as sysdba" ${SUITE_DIR}/statement_stats.sql ${UT3_DEVELOP_SCHEMA}
    ;;
  drop)
    run_sql "${UT3_DEVELOP_SCHEMA}/${UT3_DEVELOP_SCHEMA_PASSWORD}@//${CONNECTION_STR}" ${SUITE_DIR}/purge_perf_cache.sql
    run_sql "sys/${ORACLE_PWD}@//${CONNECTION_STR} as sysdba" ${SUITE_DIR}/drop_perf_user.sql
    ;;
  *)
    echo "Usage: $0 <setup|benchmark|stats|drop>"
    exit 1
    ;;
esac
