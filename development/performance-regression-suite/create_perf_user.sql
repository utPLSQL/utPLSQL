/*
  Run as SYS (as sysdba).
  Creates the user UT3_PERF that owns the generated suite packages, dropping it first when it exists.
*/
whenever sqlerror exit failure
set feedback off

declare
  e_user_does_not_exist exception;
  pragma exception_init(e_user_does_not_exist, -1918);
begin
  execute immediate 'drop user ut3_perf cascade';
exception
  when e_user_does_not_exist then
    null;
end;
/

create user ut3_perf identified by ut3 default tablespace users quota unlimited on users;
grant create session, create procedure to ut3_perf;

exit
