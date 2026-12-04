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

  Checks that the application context <framework owner>_info can be set through the package ut_session_context.
  The check runs only when the installing user has no CREATE ANY CONTEXT privilege, so create_session_context.sql
  did not create the context and relies on a context created by a DBA.
  Setting an attribute fails with ORA-01031 when the context does not exist or uses a different package.
*/

declare
  l_can_create_context integer;
  e_insufficient_privileges exception;
  pragma exception_init(e_insufficient_privileges, -1031);
  e_compilation_error exception;
  pragma exception_init(e_compilation_error, -6550);
begin
  select count(*)
    into l_can_create_context
    from session_privs
   where privilege = 'CREATE ANY CONTEXT';

  if l_can_create_context = 0 then
    execute immediate q'[
      begin
        &&ut3_owner..ut_session_context.set_context('INSTALL_CHECK', 'Y');
        &&ut3_owner..ut_session_context.clear_context('INSTALL_CHECK');
      end;]';
    dbms_output.put_line('Application context ' || upper('&&ut3_owner._info') || ' is available');
  end if;
exception
  when e_insufficient_privileges then
    raise_application_error(
      -20000,
      'The application context ' || upper('&&ut3_owner._info') || ' does not exist or is not created using package '
      || upper('&&ut3_owner..ut_session_context') || '.' || chr(10)
      || 'Either grant the CREATE ANY CONTEXT privilege to user ' || user || ' for the time of installation,' || chr(10)
      || 'or ask a DBA to create the context before installing:' || chr(10)
      || '  create or replace context &&ut3_owner._info using &&ut3_owner..ut_session_context;' || chr(10)
      || 'Please read the installation documentation at http://utplsql.org/utPLSQL/'
    );
  when e_compilation_error then
    dbms_output.put_line(
      'User ' || user || ' cannot execute ' || upper('&&ut3_owner..ut_session_context')
      || '. The application context ' || upper('&&ut3_owner._info') || ' was not checked.'
    );
end;
/
