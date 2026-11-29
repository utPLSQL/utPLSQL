create or replace noneditionable type body ut_expectation_result is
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

  constructor function ut_expectation_result(
    self in out nocopy ut_expectation_result, a_status integer, 
    a_description varchar2, a_message clob, a_include_caller_info boolean := true
  ) return self as result is
  begin
    self.self_type            := $$plsql_unit;
    self.status               := a_status;
    self.description          := a_description;
    self.message              := a_message;
    -- Use integer(1) for Oracle 19c compatibility (boolean not supported in object type attributes)
    self.caller_info_requested := case when a_include_caller_info and (self.status = ut_utils.gc_failure) then 1 else 0 end;
    self.caller_info          := null;
    self.caller_info_cache    := null;
    self.caller_info_stack    := null;
    if self.caller_info_requested = 1 then
      -- The call stack has to be taken now, while the expectation is raised.
      -- Parsing it into the caller info is deferred to the first access of get_caller_info.
      self.caller_info_stack := dbms_utility.format_call_stack();
    end if;
    return;
  end;

  member function get_result_clob(self in ut_expectation_result) return clob is
    l_result clob;
  begin
    if self.description is not null then
      ut_utils.append_to_clob(l_result, '"'||self.description||'"');
      if self.message is not null then
        ut_utils.append_to_clob(l_result, chr(10));
      end if;
    end if;
    ut_utils.append_to_clob(l_result, self.message);
    return l_result;
  end;

  member function get_result_lines(self in ut_expectation_result) return ut_varchar2_list is
  begin
    return ut_utils.clob_to_table(get_result_clob(), 4000 );
  end;

  member function result return integer is
  begin
    return self.status;
  end;

  member function get_caller_info(self in out nocopy ut_expectation_result) return varchar2 is
  begin
    if self.caller_info_requested = 1 then
      if self.caller_info_cache is null then
        self.caller_info_cache := ut_expectation_processor.who_called_expectation(self.caller_info_stack);
        self.caller_info := self.caller_info_cache;
      end if;
      return self.caller_info_cache;
    end if;
    return null;
  end;

end;
/
