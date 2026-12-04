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

  Creates the code based access control (CBAC) role that gives invoker rights framework packages
  access to framework tables, which are not granted to the users calling the framework.
  The role is granted to the framework owner, as Oracle only allows granting a role to a program unit
  when the role is granted to the owner of that program unit.
  Each framework owner gets its own role, so packages of one utPLSQL installation cannot access tables of another one.
  The role is created only if it does not exist yet, so the installation can be repeated without uninstalling first.
  Creating the role requires the CREATE ROLE privilege.
  When the framework owner installs without that privilege, a DBA must create the role up front
  and grant it to the owner with DELEGATE OPTION (or ADMIN OPTION), so the owner can grant it to its packages:
    create role <framework owner>_cbac_modify_objects_role;
    grant <framework owner>_cbac_modify_objects_role to <framework owner> with delegate option;
*/

declare
  c_role  constant varchar2(261) := upper('&&ut3_owner._cbac_modify_objects_role');
  c_owner constant varchar2(128) := upper('&&ut3_owner');
  l_owner_has_role integer := 0;
  e_role_exists exception;
  pragma exception_init(e_role_exists, -1921);
  e_insufficient_privileges exception;
  pragma exception_init(e_insufficient_privileges, -1031);
  e_no_admin_option exception;
  pragma exception_init(e_no_admin_option, -1932);
begin
  if user = c_owner then
    select count(*)
      into l_owner_has_role
      from user_role_privs
     where granted_role = c_role
       and (admin_option = 'YES' or delegate_option = 'YES');
  end if;

  if l_owner_has_role > 0 then
    dbms_output.put_line('Role ' || c_role || ' is already granted to ' || c_owner);
  else
    dbms_output.put_line('Creating role ' || c_role || ' and granting it to ' || c_owner);
    begin
      execute immediate 'create role ' || c_role;
    exception
      when e_role_exists then
        null;
    end;
    execute immediate 'grant ' || c_role || ' to ' || c_owner;
  end if;
exception
  when e_insufficient_privileges or e_no_admin_option then
    raise_application_error(
      -20000,
      'User ' || user || ' cannot create role ' || c_role || ' or grant it to ' || c_owner || '.' || chr(10)
      || 'Either grant the CREATE ROLE privilege to user ' || user || ',' || chr(10)
      || 'or ask a DBA to create the role and grant it to ' || c_owner || ' before installing:' || chr(10)
      || '  create role ' || c_role || ';' || chr(10)
      || '  grant ' || c_role || ' to ' || c_owner || ' with delegate option;' || chr(10)
      || 'Please read the installation documentation at http://utplsql.org/utPLSQL/'
    );
end;
/
