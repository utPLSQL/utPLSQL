#!/bin/bash

# Installs utPLSQL with each installation method described in docs/userguide/install.md,
# verifies the installation and drops it again before the next method.
# Fails on the first installation or verification that does not succeed.
#
# It drops the utPLSQL owner, synonyms pointing to it, its role and application context,
# so run it only on a database used for nothing else, like the test-install job in build.yml.
#
# Uses environment variables: SQLCLI, ORACLE_PWD, CONNECTION_STR, UT3_TABLESPACE

set -eo pipefail
SCRIPT_DIR="$( cd -- "$( dirname -- "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )"
cd "${SCRIPT_DIR}/../../source"

OWNER=UT3
OWNER_PASSWORD=ut3
TABLESPACE=${UT3_TABLESPACE:-users}
TESTER=UT3_INSTALL_TESTER
TESTER_PASSWORD=ut3

run_as_sysdba() {
  "$SQLCLI" -S -L "sys/${ORACLE_PWD}@//${CONNECTION_STR}" as sysdba
}

run_as() {
  "$SQLCLI" -S -L "$1/$2@//${CONNECTION_STR}"
}

section() {
  echo
  echo "=================================================================="
  echo "$1"
  echo "=================================================================="
}

# Prints the statements of a section marked with --8<-- [start:<name>] and --8<-- [end:<name>] in a script,
# the same statements that the documentation embeds.
script_section() {
  sed -n "/--8<-- \[start:$2\]/,/--8<-- \[end:$2\]/p" "$1" | grep -v -- '--8<--'
}

create_tester() {
  run_as_sysdba <<SQL
whenever sqlerror exit failure rollback
create user ${TESTER} identified by "${TESTER_PASSWORD}" default tablespace ${TABLESPACE} quota unlimited on ${TABLESPACE};
grant create session, create procedure, create synonym to ${TESTER};
exit
SQL
}

grant_to_tester() {
  run_as ${OWNER} ${OWNER_PASSWORD} <<SQL
whenever sqlerror exit failure rollback
@create_user_grants.sql ${OWNER} ${TESTER}
exit
SQL
  run_as ${TESTER} ${TESTER_PASSWORD} <<SQL
whenever sqlerror exit failure rollback
@create_user_synonyms.sql ${OWNER} ${TESTER}
exit
SQL
}

# Usage: verify_install <Y|N trigger expected> <Y|N public synonyms expected>
verify_install() {
  local expect_trigger=$1 expect_public=$2

  run_as_sysdba <<SQL
whenever sqlerror exit failure rollback
set serveroutput on size unlimited feedback off heading off
declare
  c_owner   constant varchar2(128) := '${OWNER}';
  c_role    constant varchar2(128) := '${OWNER}_CBAC_MODIFY_OBJECTS_ROLE';
  l_count   integer;
  procedure assert_true(a_condition boolean, a_message varchar2) is
  begin
    if a_condition then
      dbms_output.put_line('OK: ' || a_message);
    else
      raise_application_error(-20000, 'FAILED: ' || a_message);
    end if;
  end;
begin
  select count(*) into l_count from dba_objects where owner = c_owner and status != 'VALID';
  assert_true(l_count = 0, 'no invalid objects in ' || c_owner);

  select count(*) into l_count from dba_objects where owner = c_owner and object_name = 'UT' and object_type = 'PACKAGE BODY';
  assert_true(l_count = 1, 'package body ' || c_owner || '.UT exists');

  select count(*) into l_count from dba_context where namespace = c_owner || '_INFO' and schema = c_owner and package = 'UT_SESSION_CONTEXT';
  assert_true(l_count = 1, 'application context ' || c_owner || '_INFO uses ' || c_owner || '.UT_SESSION_CONTEXT');

  select count(*) into l_count from dba_role_privs
   where grantee = c_owner and granted_role = c_role and (admin_option = 'YES' or delegate_option = 'YES');
  assert_true(l_count = 1, 'role ' || c_role || ' is granted to ' || c_owner || ' with admin or delegate option');

  select count(*) into l_count from dba_code_role_privs
   where owner = c_owner and role = c_role
     and object_name in ('UT_ANNOTATION_CACHE_MANAGER', 'UT_ANNOTATION_MANAGER', 'UT_SUITE_CACHE_MANAGER', 'UT_SUITE_MANAGER');
  assert_true(l_count = 4, 'role ' || c_role || ' is granted to the 4 cache packages');

  select count(*) into l_count from dba_triggers where owner = c_owner and trigger_name = 'UT_TRIGGER_ANNOTATION_PARSING' and status = 'ENABLED';
  assert_true(l_count = case '${expect_trigger}' when 'Y' then 1 else 0 end, 'DDL trigger installed: ${expect_trigger}');

  select count(*) into l_count from dba_synonyms where owner = 'PUBLIC' and table_owner = c_owner and synonym_name = 'UT';
  assert_true(l_count = case '${expect_public}' when 'Y' then 1 else 0 end, 'public synonym UT exists: ${expect_public}');

  select count(*) into l_count from dba_synonyms where owner = '${TESTER}' and table_owner = c_owner and synonym_name = 'UT';
  assert_true(l_count = case '${expect_public}' when 'Y' then 0 else 1 end, 'private synonym ${TESTER}.UT exists: ' || case '${expect_public}' when 'Y' then 'N' else 'Y' end);
end;
/
exit
SQL

  run_as ${TESTER} ${TESTER_PASSWORD} <<SQL
whenever sqlerror exit failure rollback
set serveroutput on size unlimited feedback off heading off
select 'utPLSQL version: ' || ut.version() from dual;

create or replace package test_install as
  --%suite(Installation check)

  --%test(Application context is set during the test run)
  procedure context_is_set;
end;
/
create or replace package body test_install as
  procedure context_is_set is
  begin
    ut.expect( sys_context( '${OWNER}_INFO', 'SUITE_PATH' ) ).to_equal( 'test_install' );
    ut.expect( sys_context( '${OWNER}_INFO', 'RUN_PATHS' ) ).to_be_not_null();
  end;
end;
/
exit
SQL

  if [[ "${expect_trigger}" == "Y" ]]; then
    run_as_sysdba <<SQL
whenever sqlerror exit failure rollback
set serveroutput on size unlimited feedback off heading off
declare
  l_count integer;
begin
  select count(*) into l_count
    from ${OWNER}.ut_annotation_cache_info
   where object_owner = '${TESTER}' and object_name = 'TEST_INSTALL';
  if l_count = 1 then
    dbms_output.put_line('OK: DDL trigger parsed annotations of ${TESTER}.TEST_INSTALL when it was compiled');
  else
    raise_application_error(-20000, 'FAILED: DDL trigger did not parse annotations of ${TESTER}.TEST_INSTALL');
  end if;
end;
/
exit
SQL
  fi

  run_as ${TESTER} ${TESTER_PASSWORD} <<SQL
whenever sqlerror exit failure rollback
set serveroutput on size unlimited feedback off heading off
declare
  l_summary varchar2(4000);
begin
  for r in (select column_value as line from table(ut.run('${TESTER}'))) loop
    dbms_output.put_line(r.line);
    if r.line like '% tests, % failed, % errored%' then
      l_summary := r.line;
    end if;
  end loop;
  if l_summary like '1 tests, 0 failed, 0 errored%' then
    dbms_output.put_line('OK: test run with the installed framework succeeded');
  else
    raise_application_error(-20000, 'FAILED: test run with the installed framework: ' || nvl(l_summary, 'no summary'));
  end if;
end;
/
exit
SQL
}

drop_install() {
  run_as_sysdba <<SQL
whenever sqlerror exit failure rollback
drop user ${TESTER} cascade;
@drop_utplsql_owner.sql ${OWNER}
set serveroutput on size unlimited feedback off heading off
declare
  l_count integer;
begin
  select count(*) into l_count
    from (
      select username from dba_users where username = '${OWNER}'
      union all
      select owner from dba_synonyms where table_owner = '${OWNER}'
      union all
      select role from dba_roles where role = '${OWNER}_CBAC_MODIFY_OBJECTS_ROLE'
      union all
      select namespace from dba_context where namespace = '${OWNER}_INFO'
    );
  if l_count = 0 then
    dbms_output.put_line('OK: ${OWNER}, its synonyms, role and application context are dropped');
  else
    raise_application_error(-20000, 'FAILED: ' || l_count || ' leftovers of ${OWNER} after drop_utplsql_owner.sql');
  end if;
end;
/
exit
SQL
}

section "Headless installation without DDL trigger"
run_as_sysdba <<SQL
@install_headless.sql ${OWNER} ${OWNER_PASSWORD} ${TABLESPACE}
SQL
create_tester
verify_install N Y
drop_install

section "Headless installation with DDL trigger"
run_as_sysdba <<SQL
@install_headless_with_trigger.sql ${OWNER} ${OWNER_PASSWORD} ${TABLESPACE}
SQL
create_tester
verify_install Y Y
drop_install

section "Manual installation as SYSDBA"
run_as_sysdba <<SQL
@create_utplsql_owner.sql ${OWNER} ${OWNER_PASSWORD} ${TABLESPACE}
exit
SQL
run_as_sysdba <<SQL
@install.sql ${OWNER}
exit
SQL
run_as_sysdba <<SQL
@create_synonyms_and_grants_for_public.sql ${OWNER}
exit
SQL
run_as_sysdba <<SQL
@install_ddl_trigger.sql ${OWNER}
exit
SQL
create_tester
verify_install Y Y
drop_install

section "Installation as the schema owner, schema created with create_utplsql_owner.sql, DDL trigger installed by SYSDBA"
run_as_sysdba <<SQL
@create_utplsql_owner.sql ${OWNER} ${OWNER_PASSWORD} ${TABLESPACE}
exit
SQL
run_as ${OWNER} ${OWNER_PASSWORD} <<SQL
@install.sql ${OWNER}
exit
SQL
run_as_sysdba <<SQL
@install_ddl_trigger.sql ${OWNER}
exit
SQL
create_tester
grant_to_tester
verify_install Y N

section "Upgrade as the schema owner: purge the schema, install again, DDL trigger installed again by SYSDBA"
run_as ${OWNER} ${OWNER_PASSWORD} <<SQL
@purge_utplsql_owner.sql ${OWNER}
exit
SQL
run_as_sysdba <<SQL
whenever sqlerror exit failure rollback
set serveroutput on size unlimited feedback off heading off
declare
  l_count integer;
begin
  select count(*) into l_count from dba_objects where owner = '${OWNER}';
  if l_count = 0 then
    dbms_output.put_line('OK: no objects left in ${OWNER} after purge_utplsql_owner.sql');
  else
    raise_application_error(-20000, 'FAILED: ' || l_count || ' objects left in ${OWNER} after purge_utplsql_owner.sql');
  end if;
end;
/
exit
SQL
run_as ${OWNER} ${OWNER_PASSWORD} <<SQL
@install.sql ${OWNER}
exit
SQL
run_as_sysdba <<SQL
@install_ddl_trigger.sql ${OWNER}
exit
SQL
grant_to_tester
verify_install Y N
drop_install

section "Installation as the schema owner, existing schema prepared with the statements from the documentation"
run_as_sysdba <<SQL
whenever sqlerror exit failure rollback
create user ${OWNER} identified by "${OWNER_PASSWORD}" default tablespace ${TABLESPACE};
grant create session to ${OWNER};
define ut3_owner_schema = ${OWNER}
define ut3_tablespace   = ${TABLESPACE}
$(script_section create_utplsql_owner.sql owner_privileges)
exit
SQL
run_as ${OWNER} ${OWNER_PASSWORD} <<SQL
@install.sql ${OWNER}
exit
SQL
create_tester
grant_to_tester
verify_install N N
drop_install

section "All installation methods succeeded"
