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

  Drops the utPLSQL owner with all its objects, whatever utPLSQL version is installed in it.
  It also drops the public and private synonyms that point to the owner's objects,
  and the code based access control (CBAC) role and the application context created for the owner.
  Run it as SYSDBA with the name of the utPLSQL owner as parameter.
*/
whenever sqlerror exit failure rollback
whenever oserror exit failure rollback
set echo off
set feedback off
set heading off
set verify off
set serveroutput on size unlimited

define ut3_owner_schema = &1

prompt Dropping utPLSQL user &&ut3_owner_schema, synonyms pointing to it, its role and application context

-- The statements between the markers below are embedded in the installation documentation (docs/userguide/install.md).
-- --8<-- [start:drop_owner]
declare
  c_owner constant varchar2(128) := upper('&&ut3_owner_schema');
  e_trigger_not_exists exception;
  pragma exception_init(e_trigger_not_exists, -4080);
  e_role_not_exists exception;
  pragma exception_init(e_role_not_exists, -1919);
  e_context_not_exists exception;
  pragma exception_init(e_context_not_exists, -4043);
begin
  -- The DDL trigger fires on DDL in the whole database, so it is dropped before the objects it uses
  begin
    execute immediate 'drop trigger ' || c_owner || '.ut_trigger_annotation_parsing';
  exception
    when e_trigger_not_exists then
      null;
  end;

  for s in (
    select owner, synonym_name
      from dba_synonyms
     where table_owner = c_owner
       and owner != c_owner
  ) loop
    if s.owner = 'PUBLIC' then
      execute immediate 'drop public synonym "' || s.synonym_name || '"';
    else
      execute immediate 'drop synonym "' || s.owner || '"."' || s.synonym_name || '"';
    end if;
  end loop;

  execute immediate 'drop user ' || c_owner || ' cascade';

  begin
    execute immediate 'drop role ' || c_owner || '_cbac_modify_objects_role';
  exception
    when e_role_not_exists then
      null;
  end;

  begin
    execute immediate 'drop context ' || c_owner || '_info';
  exception
    when e_context_not_exists then
      null;
  end;
end;
/
-- --8<-- [end:drop_owner]
