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

  Creates the utPLSQL owner with the privileges it needs to install utPLSQL into its own schema.
  It also creates the code based access control (CBAC) role and the application context used by utPLSQL,
  so the owner can install utPLSQL without the CREATE ROLE and CREATE ANY CONTEXT privileges.
  The role is granted to the owner with DELEGATE OPTION, which lets the owner grant it to utPLSQL packages but not to users.
*/
whenever sqlerror exit failure rollback
whenever oserror exit failure rollback
set echo off
set feedback off
set heading off
set verify off

define ut3_owner_schema = &1
define ut3_password     = &2
define ut3_tablespace   = &3

prompt Creating utPLSQL user &&ut3_owner_schema

create user &&ut3_owner_schema identified by "&&ut3_password" default tablespace &&ut3_tablespace;

prompt Granting privileges, creating role &&ut3_owner_schema._cbac_modify_objects_role and application context &&ut3_owner_schema._info

-- The statements between the markers below are embedded in the installation documentation (docs/userguide/install.md).
-- --8<-- [start:owner_privileges]
alter user &&ut3_owner_schema quota unlimited on &&ut3_tablespace;

grant create session, create sequence, create procedure, create type, create table, create view, create synonym, alter session to &&ut3_owner_schema;

grant execute on dbms_lock   to &&ut3_owner_schema;
grant execute on dbms_crypto to &&ut3_owner_schema;
grant execute on dbms_lob    to &&ut3_owner_schema;
grant execute on dbms_xmlgen to &&ut3_owner_schema;
grant execute on dbms_sql    to &&ut3_owner_schema;
grant execute on dbms_random to &&ut3_owner_schema;

declare
  e_role_exists exception;
  pragma exception_init(e_role_exists, -1921);
begin
  execute immediate 'create role &&ut3_owner_schema._cbac_modify_objects_role';
exception
  when e_role_exists then
    null;
end;
/

grant &&ut3_owner_schema._cbac_modify_objects_role to &&ut3_owner_schema with delegate option;

create or replace context &&ut3_owner_schema._info using &&ut3_owner_schema..ut_session_context;
-- --8<-- [end:owner_privileges]

