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

  Drops all objects in the utPLSQL schema, whatever utPLSQL version is installed in it.
  The schema, the code based access control (CBAC) role and the application context stay,
  so utPLSQL can be installed into the schema again without a DBA.
  Run it as the utPLSQL schema owner with the name of the utPLSQL schema as parameter.
  The script stops without dropping anything when it is run by another user.
*/
whenever sqlerror exit failure rollback
whenever oserror exit failure rollback
set echo off
set feedback off
set heading off
set verify off
set serveroutput on size unlimited

define ut3_owner_schema = &1

prompt Dropping all objects in schema &&ut3_owner_schema

-- The statements between the markers below are embedded in the installation documentation (docs/userguide/install.md).
-- --8<-- [start:purge_owner]
declare
  e_object_not_exists exception;
  pragma exception_init(e_object_not_exists, -4043);
  e_table_not_exists exception;
  pragma exception_init(e_table_not_exists, -942);
begin
  if user != upper('&&ut3_owner_schema') then
    raise_application_error(-20000, 'Connect as &&ut3_owner_schema to purge schema &&ut3_owner_schema.. Connected as ' || user || '.');
  end if;
  for o in (
    select object_type, object_name
      from user_objects
     where object_type in ('TRIGGER', 'TABLE', 'VIEW', 'SEQUENCE', 'SYNONYM', 'PACKAGE', 'PROCEDURE', 'FUNCTION', 'TYPE')
       and object_name not like 'BIN$%'
       -- nested table storage and overflow segments of index-organized tables are dropped with their parent table
       and object_name not in (
             select table_name from user_nested_tables
             union all
             select table_name from user_tables where iot_type = 'IOT_OVERFLOW'
           )
     order by case object_type when 'TRIGGER' then 1 when 'TABLE' then 2 else 3 end
  ) loop
    begin
      execute immediate 'drop ' || o.object_type || ' "' || o.object_name || '"'
        || case o.object_type when 'TABLE' then ' cascade constraints purge' when 'TYPE' then ' force' end;
    exception
      -- objects dropped together with an object dropped before
      when e_object_not_exists or e_table_not_exists then
        null;
    end;
  end loop;
end;
/
-- --8<-- [end:purge_owner]
