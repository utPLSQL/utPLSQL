create or replace noneditionable package body ut_test_case_values as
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
  */

  type tt_json is table of clob index by varchar2(4000 char);
  g_json tt_json;

  function get_key(a_owner varchar2, a_test_path varchar2) return varchar2 is
  begin
    return upper(a_owner) || ':' || a_test_path;
  end;

  procedure set_json(a_owner varchar2, a_test_path varchar2, a_json clob) is
  begin
    g_json(get_key(a_owner, a_test_path)) := a_json;
  end;

  function get_json(a_owner varchar2, a_test_path varchar2) return clob is
    l_key varchar2(4000 char) := get_key(a_owner, a_test_path);
  begin
    return case when g_json.exists(l_key) then g_json(l_key) end;
  end;

  procedure remove_json(a_owner varchar2, a_test_path varchar2) is
  begin
    g_json.delete(get_key(a_owner, a_test_path));
  end;

end;
/
