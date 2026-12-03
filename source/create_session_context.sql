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

  Creates the application context <framework owner>_info used by the package ut_session_context.
  Creating a context requires the CREATE ANY CONTEXT privilege.
  When the installing user does not have it, the context must have been created up front by a DBA with:
    create context <framework owner>_info using <framework owner>.ut_session_context;
  The installation then uses that context, and check_session_context.sql verifies it once ut_session_context is installed.
*/

declare
  l_can_create_context integer;
begin
  select count(*)
    into l_can_create_context
    from session_privs
   where privilege = 'CREATE ANY CONTEXT';

  if l_can_create_context > 0 then
    dbms_output.put_line('Creating application context ' || upper('&&ut3_owner._info'));
    execute immediate 'create or replace context &&ut3_owner._info using &&ut3_owner..ut_session_context';
  else
    dbms_output.put_line(
      'User ' || user || ' has no CREATE ANY CONTEXT privilege. Using the existing application context '
      || upper('&&ut3_owner._info') || ', it is checked after installing ' || upper('&&ut3_owner..ut_session_context')
    );
  end if;
end;
/
