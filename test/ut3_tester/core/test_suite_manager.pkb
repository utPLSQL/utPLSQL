create or replace package body test_suite_manager is

  ex_obj_doesnt_exist exception;
  pragma exception_init(ex_obj_doesnt_exist, -04043);

  procedure create_dummy_long_test_package is
  begin
    ut3_tester_helper.run_helper.create_dummy_long_test_package();
  end;

  procedure drop_dummy_long_test_package is
  begin
    ut3_tester_helper.run_helper.drop_dummy_long_test_package();
  end;

  procedure compile_dummy_packages is
    pragma autonomous_transaction;
  begin
    execute immediate q'[create or replace package test_package_1 is

  --%suite
  --%displayname(test_package_1)
  --%suitepath(tests)
  --%rollback(manual)

  gv_glob_val number;

  --%beforeeach
  procedure global_setup;

  --%aftereach
  procedure global_teardown;

  --%test
  --%displayname(Test1 from test package 1)
  procedure test1;

  --%test(Test2 from test package 1)
  --%beforetest(test2_setup)
  --%aftertest(test2_teardown)
  procedure test2;

  procedure test2_setup;

  procedure test2_teardown;

end test_package_1;]';

    execute immediate q'[create or replace package body test_package_1 is
  gv_var_1 number;
  gv_var_1_temp number;

  procedure global_setup is
  begin
    gv_var_1    := 1;
    gv_glob_val := 1;
  end;

  procedure global_teardown is
  begin
    gv_var_1    := 0;
    gv_glob_val := 0;
  end;

  procedure test1 is
  begin
    ut.expect(gv_var_1, 'Some expectation').to_equal(1);
  end;

  procedure test2 is
  begin
    ut.expect(gv_var_1, 'Some expectation').to_equal(2);
  end;

  procedure test2_setup is
  begin
    gv_var_1_temp := gv_var_1;
    gv_var_1      := 2;
  end;

  procedure test2_teardown is
  begin
    gv_var_1      := gv_var_1_temp;
    gv_var_1_temp := null;
  end;

end test_package_1;]';

    execute immediate q'[create or replace package test_package_2 is
  --%suite
  --%suitepath(tests.test_package_1)

  gv_glob_val varchar2(1);

  --%beforeeach
  procedure global_setup;

  --%aftereach
  procedure global_teardown;

  --%test
  procedure test1;

  --%test
  --%beforetest(test2_setup)
  --%aftertest(test2_teardown)
  procedure test2;

  procedure test2_setup;

  procedure test2_teardown;

  --%beforeall
  procedure context_setup;

  --%test(Test in a context)
  procedure context_test;

  --%afterall
  procedure context_teardown;

end test_package_2;]';

    execute immediate q'[create or replace package body test_package_2 is
  gv_var_1 varchar2(1);
  gv_var_1_temp varchar2(1);

  procedure global_setup is
  begin
    gv_var_1    := 'a';
    gv_glob_val := 'z';
  end;

  procedure global_teardown is
  begin
    gv_var_1    := 'n';
    gv_glob_val := 'n';
  end;

  procedure test1 is
  begin
    ut.expect(gv_var_1).to_equal('a');
  end;

  procedure test2 is
  begin
    ut.expect(gv_var_1).to_equal('b');
  end;

  procedure test2_setup is
  begin
    gv_var_1_temp := gv_var_1;
    gv_var_1      := 'b';
  end;

  procedure test2_teardown is
  begin
    gv_var_1      := gv_var_1_temp;
    gv_var_1_temp := null;
  end;

  procedure context_setup is
  begin
    gv_var_1_temp := gv_var_1 || 'a';
  end;

  procedure context_test is
  begin
    ut.expect(gv_var_1_temp, 'Some expectation').to_equal('na');
  end;

  procedure context_teardown is
  begin
    gv_var_1_temp := null;
  end;

end test_package_2;]';

    execute immediate q'[create or replace package test_package_3 is
  --%suite
  --%suitepath(tests2)
  --%rollback(auto)

  gv_glob_val number;

  --%beforeeach
  procedure global_setup;

  --%aftereach
  procedure global_teardown;

  --%test
  --%rollback(auto)
  procedure test1;

  --%test
  --%beforetest(test2_setup)
  --%aftertest(test2_teardown)
  procedure test2;

  procedure test2_setup;

  procedure test2_teardown;

  --%test
  --%disabled
  procedure disabled_test;

end test_package_3;]';

    execute immediate q'[create or replace package body test_package_3 is
  gv_var_1 number;
  gv_var_1_temp number;

  procedure global_setup is
  begin
    gv_var_1    := 1;
    gv_glob_val := 1;
  end;

  procedure global_teardown is
  begin
    gv_var_1    := 0;
    gv_glob_val := 0;
  end;

  procedure test1 is
  begin
    ut.expect(gv_var_1).to_equal(1);
  end;

  procedure test2 is
  begin
    ut.expect(gv_var_1).to_equal(2);
  end;

  procedure test2_setup is
  begin
    gv_var_1_temp := gv_var_1;
    gv_var_1      := 2;
  end;

  procedure test2_teardown is
  begin
    gv_var_1      := gv_var_1_temp;
    gv_var_1_temp := null;
  end;

  procedure disabled_test is
  begin
    null;
  end;

end test_package_3;]';

    execute immediate q'[create or replace package test_package_with_ctx is

  --%suite(test_package_with_ctx)

  gv_glob_val number;

  --%context(Some context description)
  --%name(some_context)

  --%test
  --%displayname(Test1 from test package 1)
  procedure test1;

  --%endcontext

end test_package_with_ctx;]';

    execute immediate q'[create or replace package body test_package_with_ctx is

  procedure test1 is
  begin
    null;
  end;

end test_package_with_ctx;]';

    execute immediate q'[create or replace package test1_frontwildcard is

  --%suite
  --%displayname(test1_frontwildcard)
  --%suitepath(front_wildcard)
  --%rollback(manual)

  --%test
  --%displayname(Test1 from test test1_frontwildcard)
  procedure first_test;

  --%test
  --%displayname(Test2 from test test1_frontwildcard)
  procedure second_test;

end test1_frontwildcard;]';

    execute immediate q'[create or replace package body test1_frontwildcard is

  procedure first_test is
  begin
    ut.expect(1).to_equal(1);
  end;

  procedure second_test is
  begin
    ut.expect(1).to_equal(2);
  end;

end test1_frontwildcard;]';

    execute immediate q'[create or replace package test2_frontwildcard is

  --%suite
  --%displayname(test2_frontwildcard)
  --%suitepath(front_wildcard)
  --%rollback(manual)

  --%test
  --%displayname(Test1 from test package test2_frontwildcard)
  procedure first_test;

end test2_frontwildcard;]';

    execute immediate q'[create or replace package body test2_frontwildcard is

  procedure first_test is
  begin
    ut.expect(1).to_equal(1);
  end;

end test2_frontwildcard;]';

    execute immediate q'[create or replace package middle_test1_wildcard is

  --%suite
  --%displayname(middle_test1_wildcard)
  --%suitepath(wild_middle_card)
  --%rollback(manual)

  --%test
  --%displayname(Test1 from test middle_test1_wildcard)
  procedure middle_first_test;

  --%test
  --%displayname(Test2 from test middle_test1_wildcard)
  procedure middle_second_test;

end middle_test1_wildcard;]';

    execute immediate q'[create or replace package body middle_test1_wildcard is

  procedure middle_first_test is
  begin
    ut.expect(1).to_equal(1);
  end;

  procedure middle_second_test is
  begin
    ut.expect(1).to_equal(2);
  end;

end middle_test1_wildcard;]';

    execute immediate q'[create or replace package middle_test2_wildcard is

  --%suite
  --%displayname(middle_test2_wildcard)
  --%suitepath(wild_middle_card)
  --%rollback(manual)

  --%test
  --%displayname(Test1 from test package middle_test2_wildcard)
  procedure middle_first_test;

end middle_test2_wildcard;]';

    execute immediate q'[create or replace package body middle_test2_wildcard is

  procedure middle_first_test is
  begin
    ut.expect(1).to_equal(1);
  end;

end middle_test2_wildcard;]';

    execute immediate q'[create or replace package test1_multi_wildcard is

  --%suite
  --%displayname(test1_multi_wildcard)
  --%suitepath(wildcard_multi_asterisks)
  --%rollback(manual)

  --%test
  --%displayname(Test1 from test test1_multi_wildcard)
  procedure first_multi_test1;

  --%test
  --%displayname(Test2 from test test1_multi_wildcard)
  procedure second_multi_test2;

end test1_multi_wildcard;]';

    execute immediate q'[create or replace package body test1_multi_wildcard is

  procedure first_multi_test1 is
  begin
    ut.expect(1).to_equal(1);
  end;

  procedure second_multi_test2 is
  begin
    ut.expect(1).to_equal(2);
  end;

end test1_multi_wildcard;]';

    execute immediate q'[create or replace package test2_multi_wildcard is

  --%suite
  --%displayname(test2_multi_wildcard)
  --%suitepath(wildcard_multi_asterisks)
  --%rollback(manual)

  --%test
  --%displayname(Test1 from test package test2_multi_wildcard)
  procedure first_multi_test1;

end test2_multi_wildcard;]';

    execute immediate q'[create or replace package body test2_multi_wildcard is

  procedure first_multi_test1 is
  begin
    ut.expect(1).to_equal(1);
  end;

end test2_multi_wildcard;]';

  end;

  procedure drop_dummy_packages is
    pragma autonomous_transaction;
  begin
    execute immediate 'drop package test_package_1';
    execute immediate 'drop package test_package_2';
    execute immediate 'drop package test_package_3';
    execute immediate 'drop package test_package_with_ctx';
    execute immediate 'drop package test1_frontwildcard';   
    execute immediate 'drop package test2_frontwildcard';  
    execute immediate 'drop package middle_test1_wildcard';   
    execute immediate 'drop package middle_test2_wildcard';    
    execute immediate 'drop package test1_multi_wildcard';    
    execute immediate 'drop package test2_multi_wildcard';                   
  end;

  procedure test_schema_run is
    c_path           constant varchar2(100) := sys_context('USERENV', 'CURRENT_USER');
    l_objects_to_run ut3_develop.ut_suite_items := ut3_develop.ut_suite_items();
    l_all_objects_to_run ut3_develop.ut_suite_items;

    l_test0_suite ut3_develop.ut_logical_suite;
    l_test1_suite ut3_develop.ut_logical_suite;
    l_test2_suite ut3_develop.ut_logical_suite;
  begin
    --Act
    l_all_objects_to_run := ut3_develop.ut_suite_manager.configure_execution_by_path(ut3_develop.ut_varchar2_list(c_path));

    for i in 1..l_all_objects_to_run.count loop
      if l_all_objects_to_run(i).name in ('tests', 'tests2') then
        l_objects_to_run.extend;
        l_objects_to_run(l_objects_to_run.last) := l_all_objects_to_run(i);
      end if;
    end loop;

    --Assert
    ut.expect(l_objects_to_run.count).to_equal(2);

    for i in 1 .. 2 loop
      l_test0_suite := treat(l_objects_to_run(i) as ut3_develop.ut_logical_suite);
      ut.expect(l_test0_suite.name in ('tests', 'tests2')).to_be_true;

      l_test1_suite := treat(l_test0_suite.items(1) as ut3_develop.ut_logical_suite);

      case l_test0_suite.name
        when 'tests' then
          ut.expect(l_test1_suite.name).to_equal('test_package_1');
          ut.expect(l_test1_suite.items.count).to_equal(3);
          ut.expect(l_test1_suite.rollback_type).to_equal(ut3_develop.ut_utils.gc_rollback_manual);
          l_test2_suite := treat(l_test1_suite.items(1) as ut3_develop.ut_logical_suite);

          ut.expect(l_test2_suite.name).to_equal('test_package_2');
          ut.expect(l_test2_suite.items.count).to_equal(3);
          ut.expect(l_test2_suite.rollback_type).to_equal(ut3_develop.ut_utils.gc_rollback_manual);
        when 'tests2' then
          ut.expect(l_test1_suite.name).to_equal('test_package_3');
          ut.expect(l_test1_suite.items.count).to_equal(3);
      end case;

    end loop;

  end;

  function count_tests(a_items ut3_develop.ut_suite_items) return integer is
    l_count integer := 0;
  begin
    for i in 1 .. a_items.count loop
      if a_items(i) is of (ut3_develop.ut_test) then
        l_count := l_count + 1;
      else
        l_count := l_count + count_tests(treat(a_items(i) as ut3_develop.ut_logical_suite).items);
      end if;
    end loop;
    return l_count;
  end;

  procedure test_overlapping_paths is
    c_owner          varchar2(128) := sys_context('USERENV', 'CURRENT_USER');
    l_expected_items ut3_develop.ut_suite_items;
    l_objects_to_run ut3_develop.ut_suite_items;
  begin
    --Arrange
    l_expected_items := ut3_develop.ut_suite_manager.configure_execution_by_path(ut3_develop.ut_varchar2_list(c_owner||':tests'));
    --Act - the packages are part of the suitepath
    l_objects_to_run := ut3_develop.ut_suite_manager.configure_execution_by_path(
      ut3_develop.ut_varchar2_list(c_owner||':tests', c_owner||'.test_package_1', c_owner||'.test_package_2')
    );
    --Assert
    ut.expect(count_tests(l_expected_items)).to_be_greater_than(0);
    ut.expect(l_objects_to_run.count).to_equal(1);
    ut.expect(count_tests(l_objects_to_run)).to_equal(count_tests(l_expected_items));
  end;

  procedure test_top2_by_name is
    c_path varchar2(100) := sys_context('USERENV', 'CURRENT_USER')||'.test_package_2';
    l_objects_to_run ut3_develop.ut_suite_items;

    l_test0_suite ut3_develop.ut_logical_suite;
    l_test1_suite ut3_develop.ut_logical_suite;
    l_test2_suite ut3_develop.ut_logical_suite;
  begin
  --Act
    l_objects_to_run := ut3_develop.ut_suite_manager.configure_execution_by_path(ut3_develop.ut_varchar2_list(c_path));

  --Assert
    ut.expect(l_objects_to_run.count).to_equal(1);
    l_test0_suite := treat(l_objects_to_run(1) as ut3_develop.ut_logical_suite);

    ut.expect(l_test0_suite.name).to_equal('tests');
    ut.expect(l_test0_suite.items.count).to_equal(1);
    l_test1_suite :=  treat(l_test0_suite.items(1) as ut3_develop.ut_logical_suite);

    ut.expect(l_test1_suite.name).to_equal('test_package_1');
    ut.expect(l_test1_suite.items.count).to_equal(1);
    ut.expect(l_test1_suite.rollback_type).to_equal(ut3_develop.ut_utils.gc_rollback_manual);
    l_test2_suite :=  treat(l_test1_suite.items(1) as ut3_develop.ut_logical_suite);

    ut.expect(l_test2_suite.name).to_equal('test_package_2');
    ut.expect(l_test2_suite.rollback_type).to_equal(ut3_develop.ut_utils.gc_rollback_manual);
    ut.expect(l_test2_suite.items.count).to_equal(3);
  end;

  procedure test_top2_bt_name_cur_user is
    c_path varchar2(100) := 'test_package_2';
    l_objects_to_run ut3_develop.ut_suite_items;

    l_test0_suite ut3_develop.ut_logical_suite;
    l_test1_suite ut3_develop.ut_logical_suite;
    l_test2_suite ut3_develop.ut_logical_suite;
  begin
  --Act
    l_objects_to_run := ut3_develop.ut_suite_manager.configure_execution_by_path(ut3_develop.ut_varchar2_list(c_path));

  --Assert
    ut.expect(l_objects_to_run.count).to_equal(1);
    l_test0_suite := treat(l_objects_to_run(1) as ut3_develop.ut_logical_suite);

    ut.expect(l_test0_suite.name).to_equal('tests');
    ut.expect(l_test0_suite.items.count).to_equal(1);
    l_test1_suite :=  treat(l_test0_suite.items(1) as ut3_develop.ut_logical_suite);

    ut.expect(l_test1_suite.name).to_equal('test_package_1');
    ut.expect(l_test1_suite.items.count).to_equal(1);
    ut.expect(l_test1_suite.rollback_type).to_equal(ut3_develop.ut_utils.gc_rollback_manual);
    l_test2_suite :=  treat(l_test1_suite.items(1) as ut3_develop.ut_logical_suite);

    ut.expect(l_test2_suite.name).to_equal('test_package_2');
    ut.expect(l_test2_suite.rollback_type).to_equal(ut3_develop.ut_utils.gc_rollback_manual);
    ut.expect(l_test2_suite.items.count).to_equal(3);
  end;

  procedure test_by_path_to_subsuite is
    c_path varchar2(100) := sys_context('USERENV', 'CURRENT_USER')||':tests.test_package_1.test_package_2';
    l_objects_to_run ut3_develop.ut_suite_items;

    l_test0_suite ut3_develop.ut_logical_suite;
    l_test1_suite ut3_develop.ut_logical_suite;
    l_test2_suite ut3_develop.ut_logical_suite;
  begin
  --Act
    l_objects_to_run := ut3_develop.ut_suite_manager.configure_execution_by_path(ut3_develop.ut_varchar2_list(c_path));

  --Assert
    ut.expect(l_objects_to_run.count).to_equal(1);
    l_test0_suite := treat(l_objects_to_run(1) as ut3_develop.ut_logical_suite);

    ut.expect(l_test0_suite.name).to_equal('tests');
    ut.expect(l_test0_suite.items.count).to_equal(1);
    l_test1_suite :=  treat(l_test0_suite.items(1) as ut3_develop.ut_logical_suite);

    ut.expect(l_test1_suite.name).to_equal('test_package_1');
    ut.expect(l_test1_suite.items.count).to_equal(1);
    l_test2_suite :=  treat(l_test1_suite.items(1) as ut3_develop.ut_logical_suite);

    ut.expect(l_test2_suite.name).to_equal('test_package_2');
    ut.expect(l_test2_suite.items.count).to_equal(3);
  end;

  procedure test_by_path_to_subsuite_cu is
    c_path varchar2(100) := ':tests.test_package_1.test_package_2';
    l_objects_to_run ut3_develop.ut_suite_items;

    l_test0_suite ut3_develop.ut_logical_suite;
    l_test1_suite ut3_develop.ut_logical_suite;
    l_test2_suite ut3_develop.ut_logical_suite;
  begin
  --Act
    l_objects_to_run := ut3_develop.ut_suite_manager.configure_execution_by_path(ut3_develop.ut_varchar2_list(c_path));

  --Assert
    ut.expect(l_objects_to_run.count).to_equal(1);
    l_test0_suite := treat(l_objects_to_run(1) as ut3_develop.ut_logical_suite);

    ut.expect(l_test0_suite.name).to_equal('tests');
    ut.expect(l_test0_suite.items.count).to_equal(1);
    l_test1_suite :=  treat(l_test0_suite.items(1) as ut3_develop.ut_logical_suite);

    ut.expect(l_test1_suite.name).to_equal('test_package_1');
    ut.expect(l_test1_suite.items.count).to_equal(1);
    l_test2_suite :=  treat(l_test1_suite.items(1) as ut3_develop.ut_logical_suite);

    ut.expect(l_test2_suite.name).to_equal('test_package_2');
    ut.expect(l_test2_suite.items.count).to_equal(3);
  end;

   procedure test_subsute_proc_by_path is
    c_path varchar2(100) := sys_context('USERENV', 'CURRENT_USER')||':tests.test_package_1.test_package_2.test2';
    l_objects_to_run ut3_develop.ut_suite_items;

    l_test0_suite ut3_develop.ut_logical_suite;
    l_test1_suite ut3_develop.ut_logical_suite;
    l_test2_suite ut3_develop.ut_logical_suite;
    l_test_proc ut3_develop.ut_test;
  begin
  --Act
    l_objects_to_run := ut3_develop.ut_suite_manager.configure_execution_by_path(ut3_develop.ut_varchar2_list(c_path));

  --Assert
    ut.expect(l_objects_to_run.count).to_equal(1);
    l_test0_suite := treat(l_objects_to_run(1) as ut3_develop.ut_logical_suite);

    ut.expect(l_test0_suite.name).to_equal('tests');
    ut.expect(l_test0_suite.items.count).to_equal(1);
    l_test1_suite :=  treat(l_test0_suite.items(1) as ut3_develop.ut_logical_suite);

    ut.expect(l_test1_suite.name).to_equal('test_package_1');
    ut.expect(l_test1_suite.rollback_type).to_equal(ut3_develop.ut_utils.gc_rollback_manual);
    ut.expect(l_test1_suite.items.count).to_equal(1);
    l_test2_suite :=  treat(l_test1_suite.items(1) as ut3_develop.ut_logical_suite);

    ut.expect(l_test2_suite.name).to_equal('test_package_2');
    ut.expect(l_test2_suite.rollback_type).to_equal(ut3_develop.ut_utils.gc_rollback_manual);
    ut.expect(l_test2_suite.items.count).to_equal(1);

    l_test_proc := treat(l_test2_suite.items(1) as ut3_develop.ut_test);
    ut.expect(l_test_proc.name).to_equal('test2');
    ut.expect(l_test_proc.rollback_type).to_equal(ut3_develop.ut_utils.gc_rollback_manual);
    ut.expect(l_test_proc.before_test_list.count).to_be_greater_than(0);
    ut.expect(l_test_proc.after_test_list.count).to_be_greater_than(0);

  end;

   procedure test_subsute_proc_by_path_cu is
    c_path varchar2(100) := ':tests.test_package_1.test_package_2.test2';
    l_objects_to_run ut3_develop.ut_suite_items;

    l_test0_suite ut3_develop.ut_logical_suite;
    l_test1_suite ut3_develop.ut_logical_suite;
    l_test2_suite ut3_develop.ut_logical_suite;
    l_test_proc ut3_develop.ut_test;
  begin
  --Act
    l_objects_to_run := ut3_develop.ut_suite_manager.configure_execution_by_path(ut3_develop.ut_varchar2_list(c_path));

  --Assert
    ut.expect(l_objects_to_run.count).to_equal(1);
    l_test0_suite := treat(l_objects_to_run(1) as ut3_develop.ut_logical_suite);

    ut.expect(l_test0_suite.name).to_equal('tests');
    ut.expect(l_test0_suite.items.count).to_equal(1);
    l_test1_suite :=  treat(l_test0_suite.items(1) as ut3_develop.ut_logical_suite);

    ut.expect(l_test1_suite.name).to_equal('test_package_1');
    ut.expect(l_test1_suite.items.count).to_equal(1);
    l_test2_suite :=  treat(l_test1_suite.items(1) as ut3_develop.ut_logical_suite);

    ut.expect(l_test2_suite.name).to_equal('test_package_2');
    ut.expect(l_test2_suite.items.count).to_equal(1);

    l_test_proc := treat(l_test2_suite.items(1) as ut3_develop.ut_test);
    ut.expect(l_test_proc.name).to_equal('test2');
    ut.expect(l_test_proc.before_test_list.count).to_be_greater_than(0);
    ut.expect(l_test_proc.after_test_list.count).to_be_greater_than(0);
  end;

  procedure test_top_pack_by_name is
    c_path varchar2(100) := sys_context('USERENV', 'CURRENT_USER')||'.test_package_1';
    l_objects_to_run ut3_develop.ut_suite_items;

    l_test0_suite ut3_develop.ut_logical_suite;
    l_test1_suite ut3_develop.ut_suite;
  begin
  --Act
    l_objects_to_run := ut3_develop.ut_suite_manager.configure_execution_by_path(ut3_develop.ut_varchar2_list(c_path));

  --Assert
    ut.expect(l_objects_to_run.count).to_equal(1);
    l_test0_suite := treat(l_objects_to_run(1) as ut3_develop.ut_logical_suite);

    ut.expect(l_test0_suite.name).to_equal('tests');
    ut.expect(l_test0_suite.items.count).to_equal(1);
    l_test1_suite :=  treat(l_test0_suite.items(1) as ut3_develop.ut_suite);

    ut.expect(l_test1_suite.name).to_equal('test_package_1');
    ut.expect(l_test1_suite.items.count).to_equal(2);

    ut.expect(l_test1_suite.items(1).name).to_equal('test1');
    ut.expect(l_test1_suite.items(1).description).to_equal('Test1 from test package 1');
    ut.expect(treat(l_test1_suite.items(1) as ut3_develop.ut_test).before_test_list.count).to_equal(0);
    ut.expect(treat(l_test1_suite.items(1) as ut3_develop.ut_test).after_test_list.count).to_equal(0);
    ut.expect(treat(l_test1_suite.items(1) as ut3_develop.ut_test).before_each_list.count).to_be_greater_than(0);
    ut.expect(treat(l_test1_suite.items(1) as ut3_develop.ut_test).disabled_flag).to_equal(0);

    ut.expect(l_test1_suite.items(2).name).to_equal('test2');
    ut.expect(l_test1_suite.items(2).description).to_equal('Test2 from test package 1');
    ut.expect(treat(l_test1_suite.items(2) as ut3_develop.ut_test).before_test_list.count).to_be_greater_than(0);
    ut.expect(treat(l_test1_suite.items(2) as ut3_develop.ut_test).after_test_list.count).to_be_greater_than(0);
    ut.expect(treat(l_test1_suite.items(2) as ut3_develop.ut_test).before_each_list.count).to_be_greater_than(0);
    ut.expect(treat(l_test1_suite.items(2) as ut3_develop.ut_test).disabled_flag).to_equal(0);

  end;

  procedure test_top_pack_by_name_cu is
    c_path varchar2(100) := 'test_package_1';
    l_objects_to_run ut3_develop.ut_suite_items;

    l_test0_suite ut3_develop.ut_logical_suite;
    l_test1_suite ut3_develop.ut_suite;
    l_test2_suite ut3_develop.ut_suite;
  begin
  --Act
    l_objects_to_run := ut3_develop.ut_suite_manager.configure_execution_by_path(ut3_develop.ut_varchar2_list(c_path));

  --Assert
    ut.expect(l_objects_to_run.count).to_equal(1);
    l_test0_suite := treat(l_objects_to_run(1) as ut3_develop.ut_logical_suite);

    ut.expect(l_test0_suite.name).to_equal('tests');
    ut.expect(l_test0_suite.items.count).to_equal(1);
    l_test1_suite :=  treat(l_test0_suite.items(1) as ut3_develop.ut_suite);

    ut.expect(l_test1_suite.name).to_equal('test_package_1');
    ut.expect(l_test1_suite.items.count).to_equal(2);

    ut.expect(l_test1_suite.items(1).name).to_equal('test1');
    ut.expect(l_test1_suite.items(1).description).to_equal('Test1 from test package 1');
    ut.expect(treat(l_test1_suite.items(1) as ut3_develop.ut_test).before_test_list.count).to_equal(0);
    ut.expect(treat(l_test1_suite.items(1) as ut3_develop.ut_test).after_test_list.count).to_equal(0);
    ut.expect(treat(l_test1_suite.items(1) as ut3_develop.ut_test).before_each_list.count).to_be_greater_than(0);
    ut.expect(treat(l_test1_suite.items(1) as ut3_develop.ut_test).disabled_flag).to_equal(0);

    ut.expect(l_test1_suite.items(2).name).to_equal('test2');
    ut.expect(l_test1_suite.items(2).description).to_equal('Test2 from test package 1');
    ut.expect(treat(l_test1_suite.items(2) as ut3_develop.ut_test).before_test_list.count).to_be_greater_than(0);
    ut.expect(treat(l_test1_suite.items(2) as ut3_develop.ut_test).after_test_list.count).to_be_greater_than(0);
    ut.expect(treat(l_test1_suite.items(2) as ut3_develop.ut_test).before_each_list.count).to_be_greater_than(0);
    ut.expect(treat(l_test1_suite.items(2) as ut3_develop.ut_test).disabled_flag).to_equal(0);

  end;

  procedure test_top_pack_by_path is
    c_path varchar2(100) := sys_context('USERENV', 'CURRENT_USER')||':tests';
    l_objects_to_run ut3_develop.ut_suite_items;

    l_test0_suite ut3_develop.ut_logical_suite;
    l_test1_suite ut3_develop.ut_logical_suite;
    l_test2_suite ut3_develop.ut_logical_suite;
  begin
  --Act
    l_objects_to_run := ut3_develop.ut_suite_manager.configure_execution_by_path(ut3_develop.ut_varchar2_list(c_path));

  --Assert
    ut.expect(l_objects_to_run.count).to_equal(1);
    l_test0_suite := treat(l_objects_to_run(1) as ut3_develop.ut_logical_suite);

    ut.expect(l_test0_suite.name).to_equal('tests');
    ut.expect(l_test0_suite.items.count).to_equal(1);
    l_test1_suite :=  treat(l_test0_suite.items(1) as ut3_develop.ut_logical_suite);

    ut.expect(l_test1_suite.name).to_equal('test_package_1');
    ut.expect(l_test1_suite.items.count).to_equal(3);
    l_test2_suite :=  treat(l_test1_suite.items(1) as ut3_develop.ut_logical_suite);

    ut.expect(l_test2_suite.name).to_equal('test_package_2');
    ut.expect(l_test2_suite.items.count).to_equal(3);
  end;

  procedure test_top_pack_by_path_cu is
    c_path varchar2(100) := ':tests';
    l_objects_to_run ut3_develop.ut_suite_items;

    l_test0_suite ut3_develop.ut_logical_suite;
    l_test1_suite ut3_develop.ut_logical_suite;
    l_test2_suite ut3_develop.ut_logical_suite;
  begin
  --Act
    l_objects_to_run := ut3_develop.ut_suite_manager.configure_execution_by_path(ut3_develop.ut_varchar2_list(c_path));

  --Assert
    ut.expect(l_objects_to_run.count).to_equal(1);
    l_test0_suite := treat(l_objects_to_run(1) as ut3_develop.ut_logical_suite);

    ut.expect(l_test0_suite.name).to_equal('tests');
    ut.expect(l_test0_suite.items.count).to_equal(1);
    l_test1_suite :=  treat(l_test0_suite.items(1) as ut3_develop.ut_logical_suite);

    ut.expect(l_test1_suite.name).to_equal('test_package_1');
    ut.expect(l_test1_suite.items.count).to_equal(3);
    l_test2_suite :=  treat(l_test1_suite.items(1) as ut3_develop.ut_logical_suite);

    ut.expect(l_test2_suite.name).to_equal('test_package_2');
    ut.expect(l_test2_suite.items.count).to_equal(3);
  end;

  procedure test_top_pck_proc_by_path is
    c_path varchar2(100) := sys_context('USERENV', 'CURRENT_USER')||':tests.test_package_1.test2';
    l_objects_to_run ut3_develop.ut_suite_items;

    l_test0_suite ut3_develop.ut_logical_suite;
    l_test1_suite ut3_develop.ut_logical_suite;
    l_test2_suite ut3_develop.ut_logical_suite;
    l_test_proc ut3_develop.ut_test;
  begin
  --Act
    l_objects_to_run := ut3_develop.ut_suite_manager.configure_execution_by_path(ut3_develop.ut_varchar2_list(c_path));

  --Assert
    ut.expect(l_objects_to_run.count).to_equal(1);
    l_test0_suite := treat(l_objects_to_run(1) as ut3_develop.ut_logical_suite);

    ut.expect(l_test0_suite.name).to_equal('tests');
    ut.expect(l_test0_suite.items.count).to_equal(1);
    l_test1_suite :=  treat(l_test0_suite.items(1) as ut3_develop.ut_logical_suite);

    ut.expect(l_test1_suite.name).to_equal('test_package_1');
    ut.expect(l_test1_suite.items.count).to_equal(1);
    l_test_proc := treat(l_test1_suite.items(1) as ut3_develop.ut_test);

    ut.expect(l_test_proc.name).to_equal('test2');
    ut.expect(l_test_proc.description).to_equal('Test2 from test package 1');
    ut.expect(l_test_proc.before_test_list.count).to_be_greater_than(0);
    ut.expect(l_test_proc.after_test_list.count).to_be_greater_than(0);
  end;

  procedure test_top_pck_proc_by_path_cu is
    c_path varchar2(100) := ':tests.test_package_1.test2';
    l_objects_to_run ut3_develop.ut_suite_items;

    l_test0_suite ut3_develop.ut_logical_suite;
    l_test1_suite ut3_develop.ut_logical_suite;
    l_test2_suite ut3_develop.ut_logical_suite;
    l_test_proc ut3_develop.ut_test;
  begin
  --Act
    l_objects_to_run := ut3_develop.ut_suite_manager.configure_execution_by_path(ut3_develop.ut_varchar2_list(c_path));

  --Assert
    ut.expect(l_objects_to_run.count).to_equal(1);
    l_test0_suite := treat(l_objects_to_run(1) as ut3_develop.ut_logical_suite);

    ut.expect(l_test0_suite.name).to_equal('tests');
    ut.expect(l_test0_suite.items.count).to_equal(1);
    l_test1_suite :=  treat(l_test0_suite.items(1) as ut3_develop.ut_logical_suite);

    ut.expect(l_test1_suite.name).to_equal('test_package_1');
    ut.expect(l_test1_suite.items.count).to_equal(1);
    l_test_proc := treat(l_test1_suite.items(1) as ut3_develop.ut_test);

    ut.expect(l_test_proc.name).to_equal('test2');
    ut.expect(l_test_proc.description).to_equal('Test2 from test package 1');
    ut.expect(l_test_proc.before_test_list.count).to_be_greater_than(0);
    ut.expect(l_test_proc.after_test_list.count).to_be_greater_than(0);
  end;

  procedure test_top_pkc_proc_by_name is
    c_path varchar2(100) := sys_context('USERENV', 'CURRENT_USER')||'.test_package_1.test2';
    l_objects_to_run ut3_develop.ut_suite_items;

    l_test0_suite ut3_develop.ut_logical_suite;
    l_test1_suite ut3_develop.ut_logical_suite;
    l_test_proc ut3_develop.ut_test;
  begin
  --Act
    l_objects_to_run := ut3_develop.ut_suite_manager.configure_execution_by_path(ut3_develop.ut_varchar2_list(c_path));

  --Assert
    ut.expect(l_objects_to_run.count).to_equal(1);
    l_test0_suite := treat(l_objects_to_run(1) as ut3_develop.ut_logical_suite);

    ut.expect(l_test0_suite.name).to_equal('tests');
    ut.expect(l_test0_suite.items.count).to_equal(1);
    l_test1_suite :=  treat(l_test0_suite.items(1) as ut3_develop.ut_logical_suite);

    ut.expect(l_test1_suite.name).to_equal('test_package_1');
    ut.expect(l_test1_suite.items.count).to_equal(1);

    l_test_proc := treat(l_test1_suite.items(1) as ut3_develop.ut_test);
    ut.expect(l_test_proc.name).to_equal('test2');
    ut.expect(l_test_proc.before_test_list.count).to_be_greater_than(0);
    ut.expect(l_test_proc.after_test_list.count).to_be_greater_than(0);
  end;

  procedure test_top_pkc_proc_by_name_cu is
    c_path varchar2(100) := 'test_package_1.test2';
    l_objects_to_run ut3_develop.ut_suite_items;

    l_test0_suite ut3_develop.ut_logical_suite;
    l_test1_suite ut3_develop.ut_logical_suite;
    l_test_proc ut3_develop.ut_test;
  begin
  --Act
    l_objects_to_run := ut3_develop.ut_suite_manager.configure_execution_by_path(ut3_develop.ut_varchar2_list(c_path));

  --Assert
    ut.expect(l_objects_to_run.count).to_equal(1);
    l_test0_suite := treat(l_objects_to_run(1) as ut3_develop.ut_logical_suite);

    ut.expect(l_test0_suite.name).to_equal('tests');
    ut.expect(l_test0_suite.items.count).to_equal(1);
    l_test1_suite :=  treat(l_test0_suite.items(1) as ut3_develop.ut_logical_suite);

    ut.expect(l_test1_suite.name).to_equal('test_package_1');
    ut.expect(l_test1_suite.items.count).to_equal(1);

    l_test_proc := treat(l_test1_suite.items(1) as ut3_develop.ut_test);
    ut.expect(l_test_proc.name).to_equal('test2');
    ut.expect(l_test_proc.before_test_list.count).to_be_greater_than(0);
    ut.expect(l_test_proc.after_test_list.count).to_be_greater_than(0);
  end;

  procedure test_top_pkc_nosub_by_name is
    c_path varchar2(100) := sys_context('USERENV', 'CURRENT_USER')||'.test_package_3';
    l_objects_to_run ut3_develop.ut_suite_items;

    l_test0_suite ut3_develop.ut_logical_suite;
    l_test1_suite ut3_develop.ut_logical_suite;
    l_test1        ut3_develop.ut_test;
    l_test3        ut3_develop.ut_test;
  begin
  --Act
    l_objects_to_run := ut3_develop.ut_suite_manager.configure_execution_by_path(ut3_develop.ut_varchar2_list(c_path));

  --Assert
    ut.expect(l_objects_to_run.count).to_equal(1);
    l_test0_suite := treat(l_objects_to_run(1) as ut3_develop.ut_logical_suite);

    ut.expect(l_test0_suite.name).to_equal('tests2');
    ut.expect(l_test0_suite.items.count).to_equal(1);
    l_test1_suite :=  treat(l_test0_suite.items(1) as ut3_develop.ut_logical_suite);

    ut.expect(l_test1_suite.name).to_equal('test_package_3');
    ut.expect(l_test1_suite.items.count).to_equal(3);

    l_test1 := treat(l_test1_suite.items(1) as ut3_develop.ut_test);
    ut.expect(l_test1.name).to_equal('test1');
    ut.expect(l_test1.DISABLED_FLAG).to_equal(0);

    l_test3 := treat(l_test1_suite.items(3) as ut3_develop.ut_test);
    ut.expect(l_test3.name).to_equal('disabled_test');
    ut.expect(l_test3.DISABLED_FLAG).to_equal(1);
  end;

  procedure test_top_pkc_nosub_by_name_cu is
    c_path varchar2(100) := 'test_package_3';
    l_objects_to_run ut3_develop.ut_suite_items;

    l_test0_suite ut3_develop.ut_logical_suite;
    l_test1_suite ut3_develop.ut_logical_suite;
    l_test1        ut3_develop.ut_test;
    l_test3        ut3_develop.ut_test;
  begin
  --Act
    l_objects_to_run := ut3_develop.ut_suite_manager.configure_execution_by_path(ut3_develop.ut_varchar2_list(c_path));

  --Assert
    ut.expect(l_objects_to_run.count).to_equal(1);
    l_test0_suite := treat(l_objects_to_run(1) as ut3_develop.ut_logical_suite);

    ut.expect(l_test0_suite.name).to_equal('tests2');
    ut.expect(l_test0_suite.items.count).to_equal(1);
    l_test1_suite :=  treat(l_test0_suite.items(1) as ut3_develop.ut_logical_suite);

    ut.expect(l_test1_suite.name).to_equal('test_package_3');
    ut.expect(l_test1_suite.items.count).to_equal(3);

    l_test1 := treat(l_test1_suite.items(1) as ut3_develop.ut_test);
    ut.expect(l_test1.name).to_equal('test1');
    ut.expect(l_test1.DISABLED_FLAG).to_equal(0);

    l_test3 := treat(l_test1_suite.items(3) as ut3_develop.ut_test);
    ut.expect(l_test3.name).to_equal('disabled_test');
    ut.expect(l_test3.DISABLED_FLAG).to_equal(1);
  end;

  procedure test_top_subpck_by_path is
    c_path varchar2(100) := sys_context('USERENV', 'CURRENT_USER')||':tests2.test_package_3';
    l_objects_to_run ut3_develop.ut_suite_items;

    l_test0_suite ut3_develop.ut_logical_suite;
    l_test1_suite ut3_develop.ut_logical_suite;
    l_test1        ut3_develop.ut_test;
    l_test3        ut3_develop.ut_test;
  begin
  --Act
    l_objects_to_run := ut3_develop.ut_suite_manager.configure_execution_by_path(ut3_develop.ut_varchar2_list(c_path));

  --Assert
    ut.expect(l_objects_to_run.count).to_equal(1);
    l_test0_suite := treat(l_objects_to_run(1) as ut3_develop.ut_logical_suite);

    ut.expect(l_test0_suite.name).to_equal('tests2');
    ut.expect(l_test0_suite.items.count).to_equal(1);
    l_test1_suite :=  treat(l_test0_suite.items(1) as ut3_develop.ut_logical_suite);

    ut.expect(l_test1_suite.name).to_equal('test_package_3');
    ut.expect(l_test1_suite.items.count).to_equal(3);

    l_test1 := treat(l_test1_suite.items(1) as ut3_develop.ut_test);
    ut.expect(l_test1.name).to_equal('test1');
    ut.expect(l_test1.DISABLED_FLAG).to_equal(0);

    l_test3 := treat(l_test1_suite.items(3) as ut3_develop.ut_test);
    ut.expect(l_test3.name).to_equal('disabled_test');
    ut.expect(l_test3.DISABLED_FLAG).to_equal(1);
  end;

  procedure test_top_subpck_by_path_cu is
    c_path varchar2(100) := ':tests2.test_package_3';
    l_objects_to_run ut3_develop.ut_suite_items;

    l_test0_suite ut3_develop.ut_logical_suite;
    l_test1_suite ut3_develop.ut_logical_suite;
    l_test1        ut3_develop.ut_test;
    l_test3        ut3_develop.ut_test;
  begin
  --Act
    l_objects_to_run := ut3_develop.ut_suite_manager.configure_execution_by_path(ut3_develop.ut_varchar2_list(c_path));

  --Assert
    ut.expect(l_objects_to_run.count).to_equal(1);
    l_test0_suite := treat(l_objects_to_run(1) as ut3_develop.ut_logical_suite);

    ut.expect(l_test0_suite.name).to_equal('tests2');
    ut.expect(l_test0_suite.items.count).to_equal(1);
    l_test1_suite :=  treat(l_test0_suite.items(1) as ut3_develop.ut_logical_suite);

    ut.expect(l_test1_suite.name).to_equal('test_package_3');
    ut.expect(l_test1_suite.items.count).to_equal(3);

    l_test1 := treat(l_test1_suite.items(1) as ut3_develop.ut_test);
    ut.expect(l_test1.name).to_equal('test1');
    ut.expect(l_test1.DISABLED_FLAG).to_equal(0);

    l_test3 := treat(l_test1_suite.items(3) as ut3_develop.ut_test);
    ut.expect(l_test3.name).to_equal('disabled_test');
    ut.expect(l_test3.DISABLED_FLAG).to_equal(1);
  end;

  procedure test_search_invalid_pck is
    l_objects_to_run ut3_develop.ut_suite_items;
  begin
    l_objects_to_run := ut3_develop.ut_suite_manager.configure_execution_by_path(ut3_develop.ut_varchar2_list('failing_invalid_spec'));
    
    ut3_develop.ut.expect(l_objects_to_run.count).to_be_greater_than(0);
    ut3_develop.ut.expect(l_objects_to_run(l_objects_to_run.first).object_name).to_equal('failing_invalid_spec');
  end;

  procedure compile_invalid_package is
    ex_compilation_error exception;
    pragma exception_init(ex_compilation_error,-24344);
    pragma autonomous_transaction;
  begin
    begin
      execute immediate q'[create or replace package failing_invalid_spec as
  --%suite
  gv_glob_val non_existing_table.id%type := 0;

  --%beforeall
  procedure before_all;
  --%test
  procedure test1;
  --%test
  procedure test2;
end;]';
    exception when ex_compilation_error then null;
    end;
    begin
      execute immediate q'[create or replace package body failing_invalid_spec as
  procedure before_all is begin gv_glob_val := 1; end;
  procedure test1 is begin ut.expect(1).to_equal(1); end;
  procedure test2 is begin ut.expect(1).to_equal(1); end;
end;]';
    exception when ex_compilation_error then null;
    end;
  end;
  procedure drop_invalid_package is
    pragma autonomous_transaction;
  begin
    execute immediate 'drop package failing_invalid_spec';
  end;

  procedure test_search_nonexisting_pck is
    l_objects_to_run ut3_develop.ut_suite_items;
  begin
    l_objects_to_run := ut3_develop.ut_suite_manager.configure_execution_by_path(ut3_develop.ut_varchar2_list('ut3_develop.failing_non_existing'));
    ut.fail('Non existing package did not raise exception');
  exception
    when others then
      ut.expect(sqlerrm).to_be_like('%failing_non_existing%');
  end;
  
  procedure test_search_nonex_pck_wild is
    l_objects_to_run ut3_develop.ut_suite_items;
  begin
    l_objects_to_run := ut3_develop.ut_suite_manager.configure_execution_by_path(ut3_develop.ut_varchar2_list('ut3_develop.failing_non_*'));
    ut.fail('Non existing package did not raise exception');
  exception
    when others then
      ut.expect(sqlerrm).to_be_like('%failing_non_*%');
  end;

  procedure test_search_nonex_prc_wild is
    l_objects_to_run ut3_develop.ut_suite_items;
  begin
    l_objects_to_run := ut3_develop.ut_suite_manager.configure_execution_by_path(ut3_develop.ut_varchar2_list('ut3_tester.test_package_1.nonexist*'));
    ut.fail('Non existing package did not raise exception');
  exception
    when others then
      ut.expect(sqlerrm).to_be_like('%nonexist*%');
  end;  

  procedure test_search_nonex_path_wild is
    l_objects_to_run ut3_develop.ut_suite_items;
  begin
    l_objects_to_run := ut3_develop.ut_suite_manager.configure_execution_by_path(ut3_develop.ut_varchar2_list('ut3_develop:failing_non_*'));
    ut.fail('Non existing path did not raise exception');
  exception
    when others then
      ut.expect(sqlerrm).to_be_like('%:failing_non_*%');
  end;

  procedure test_search_nonexist_sch_pck is
    l_objects_to_run ut3_develop.ut_suite_items;
  begin
    l_objects_to_run := ut3_develop.ut_suite_manager.configure_execution_by_path(ut3_develop.ut_varchar2_list('failing_non_existing'));
    ut.fail('Non existing package without schema did not raise exception');
  exception
    when others then
      ut.expect(sqlerrm).to_be_like('%ORA-44001: invalid schema%');
  end;
  
  procedure test_desc_with_comma is
    l_objects_to_run ut3_develop.ut_suite_items;
    l_suite          ut3_develop.ut_suite;
    l_test           ut3_develop.ut_test;
  begin
    l_objects_to_run := ut3_develop.ut_suite_manager.configure_execution_by_path(ut3_develop.ut_varchar2_list('tst_package_to_be_dropped'));

    --Assert
    ut.expect(l_objects_to_run.count).to_equal(1);

    l_suite := treat(l_objects_to_run(1) as ut3_develop.ut_suite);

    ut.expect(l_suite.name).to_equal('tst_package_to_be_dropped');
    ut.expect(l_suite.description).to_equal('A suite description, though with comma, is assigned by suite_manager');
    ut.expect(l_suite.items.count).to_equal(2);

    l_test := treat(l_suite.items(1) as ut3_develop.ut_test);

    ut.expect(l_test.name).to_equal('test1');
    ut.expect(l_test.description).to_equal('A test description, though with comma, is assigned by suite_manager');

--     l_test := treat(l_suite.items(2) as ut3_develop.ut_test);
--
--     ut.expect(l_test.name).to_equal('test2');
--     ut.expect(l_test.description).to_equal('A test description, though with comma, is assigned by suite_manager');

  end;
  procedure setup_desc_with_comma is
    pragma autonomous_transaction;
  begin
    execute immediate 'create or replace package tst_package_to_be_dropped as
  --%suite(A suite description, though with comma, is assigned by suite_manager)

  --%test(A test description, though with comma, is assigned by suite_manager)
  procedure test1;

  --%test
  --%displayname(A test description, though with comma, is assigned by suite_manager)
  procedure test2;
end;';

    execute immediate 'create or replace package body tst_package_to_be_dropped as
  procedure test1 is begin ut.expect(1).to_equal(1); end;
  procedure test2 is begin ut.expect(1).to_equal(1); end;
end;';
  end;
  procedure clean_desc_with_comma is
    pragma autonomous_transaction;
  begin
    begin
      execute immediate 'drop package tst_package_to_be_dropped';
    exception
      when ex_obj_doesnt_exist then
        null;
    end;
  end;

  procedure test_inv_cache_on_drop is
    l_test_report ut3_develop.ut_varchar2_list;
  begin

    select * bulk collect into l_test_report from table(ut3_develop.ut.run(sys_context('USERENV', 'CURRENT_USER')||'.tst_package_to_be_dropped'));

    -- drop package
    clean_inv_cache_on_drop;

    begin
      select * bulk collect into l_test_report from table(ut3_develop.ut.run(sys_context('USERENV', 'CURRENT_USER') || '.tst_package_to_be_dropped'));
      ut.fail('Cache not invalidated on package drop');
    exception
      when others then
        ut.expect(sqlerrm).to_be_like('%tst_package_to_be_dropped%does not exist%');
    end;

  end;
  procedure setup_inv_cache_on_drop is
    pragma autonomous_transaction;
  begin
    execute immediate 'create or replace package tst_package_to_be_dropped as
  --%suite

  --%test
  procedure test1;
end;';

    execute immediate 'create or replace package body tst_package_to_be_dropped as
  procedure test1 is begin ut.expect(1).to_equal(1); end;
  procedure test2 is begin ut.expect(1).to_equal(1); end;
end;';
  end;

  procedure clean_inv_cache_on_drop is
    pragma autonomous_transaction;
  begin
    execute immediate 'drop package tst_package_to_be_dropped';
  exception
    when ex_obj_doesnt_exist then
      null;
  end;

  procedure test_inv_pck_bodies is
    l_test_report ut3_develop.ut_varchar2_list;
  begin

    select * bulk collect into l_test_report from table(ut3_develop.ut.run(sys_context('USERENV', 'CURRENT_USER')||'.test_dependencies', a_support_info => 0));

    ut.expect(l_test_report(l_test_report.count-1)).to_be_like('1 test_, 0 failed, 0 errored, 0 disabled, 0 warning(s)');
    --execute immediate 'select * from table(ut3_develop.ut.run(''UT3_DEVELOP.test_dependencies'', ut3_develop.utplsql_test_reporter()))' into l_result;

--    ut.expect(l_result).to_equal(ut3_develop.ut_utils.gc_success);
  end;
  procedure setup_inv_pck_bodies is
    pragma autonomous_transaction;
  begin
    execute immediate 'create table test_dependency_table (id integer)';
    execute immediate 'create or replace package test_dependencies as
  -- %suite

  -- %test
  procedure dependant;
end;';
    execute immediate 'create or replace package body test_dependencies as
  gc_dependant_variable test_dependency_table.id%type;
  procedure dependant is begin null; end;
end;';

    execute immediate 'alter table test_dependency_table modify id number';

  end;
  procedure clean_inv_pck_bodies is
    pragma autonomous_transaction;
  begin
    execute immediate 'drop table test_dependency_table';
    execute immediate 'drop package test_dependencies';
  end;

  procedure test_pck_with_dollar is
    l_objects_to_run ut3_develop.ut_suite_items;
    l_suite          ut3_develop.ut_suite;
  begin
    --act
    l_objects_to_run := ut3_develop.ut_suite_manager.configure_execution_by_path(ut3_develop.ut_varchar2_list('tst_package_with$dollar'));

    --Assert
    ut.expect(l_objects_to_run.count).to_equal(1);

    l_suite := treat(l_objects_to_run(1) as ut3_develop.ut_suite);
    ut.expect(l_suite.name).to_equal('tst_package_with$dollar');
  end;
  procedure setup_pck_with_dollar is
    pragma autonomous_transaction;
  begin
    execute immediate 'create or replace package tst_package_with$dollar as
  --%suite

  --%test
  procedure test1;
end;';

    execute immediate 'create or replace package body tst_package_with$dollar as
  procedure test1 is begin ut.expect(1).to_equal(1); end;
  procedure test2 is begin ut.expect(1).to_equal(1); end;
end;';
  end;
  procedure clean_pck_with_dollar is
    pragma autonomous_transaction;
  begin
    execute immediate 'drop package tst_package_with$dollar';
  end;


  procedure test_pck_with_hash is
    l_objects_to_run ut3_develop.ut_suite_items;
    l_suite          ut3_develop.ut_suite;
  begin
    --act
    l_objects_to_run := ut3_develop.ut_suite_manager.configure_execution_by_path(ut3_develop.ut_varchar2_list('tst_package_with#hash'));

    --Assert
    ut.expect(l_objects_to_run.count).to_equal(1);

    l_suite := treat(l_objects_to_run(1) as ut3_develop.ut_suite);
    ut.expect(l_suite.name).to_equal('tst_package_with#hash');
  end;
  procedure setup_pck_with_hash is
    pragma autonomous_transaction;
  begin
    execute immediate 'create or replace package tst_package_with#hash as
  --%suite

  --%test
  procedure test1;
end;';

    execute immediate 'create or replace package body tst_package_with#hash as
  procedure test1 is begin ut.expect(1).to_equal(1); end;
  procedure test2 is begin ut.expect(1).to_equal(1); end;
end;';
  end;
  procedure clean_pck_with_hash is
    pragma autonomous_transaction;
  begin
    execute immediate 'drop package tst_package_with#hash';
  end;


  procedure test_test_with_dollar is
    l_objects_to_run ut3_develop.ut_suite_items;
    l_suite          ut3_develop.ut_suite;
    l_test           ut3_develop.ut_test;
  begin
    --act
    l_objects_to_run := ut3_develop.ut_suite_manager.configure_execution_by_path(ut3_develop.ut_varchar2_list('tst_package_with_dollar_test.test$1'));

    --Assert
    ut.expect(l_objects_to_run.count).to_equal(1);

    l_suite := treat(l_objects_to_run(1) as ut3_develop.ut_suite);

    ut.expect(l_suite.name).to_equal('tst_package_with_dollar_test');
    ut.expect(l_suite.items.count).to_equal(1);

    l_test := treat(l_suite.items(1) as ut3_develop.ut_test);

    ut.expect(l_test.name).to_equal('test$1');

  end;
  procedure setup_test_with_dollar is
    pragma autonomous_transaction;
  begin
    execute immediate 'create or replace package tst_package_with_dollar_test as
  --%suite

  --%test
  procedure test$1;
end;';

    execute immediate 'create or replace package body tst_package_with_dollar_test as
  procedure test$1 is begin ut.expect(1).to_equal(1); end;
end;';
  end;
  procedure clean_test_with_dollar is
    pragma autonomous_transaction;
  begin
    execute immediate 'drop package tst_package_with_dollar_test';
  end;

  procedure test_test_with_hash is
    l_objects_to_run ut3_develop.ut_suite_items;
    l_suite          ut3_develop.ut_suite;
    l_test           ut3_develop.ut_test;
  begin
    --act
    l_objects_to_run := ut3_develop.ut_suite_manager.configure_execution_by_path(ut3_develop.ut_varchar2_list('tst_package_with_hash_test.test#1'));

    --Assert
    ut.expect(l_objects_to_run.count).to_equal(1);

    l_suite := treat(l_objects_to_run(1) as ut3_develop.ut_suite);

    ut.expect(l_suite.name).to_equal('tst_package_with_hash_test');
    ut.expect(l_suite.items.count).to_equal(1);

    l_test := treat(l_suite.items(1) as ut3_develop.ut_test);

    ut.expect(l_test.name).to_equal('test#1');

  end;
  procedure setup_test_with_hash is
    pragma autonomous_transaction;
  begin
    execute immediate 'create or replace package tst_package_with_hash_test as
  --%suite

  --%test
  procedure test#1;
end;';

    execute immediate 'create or replace package body tst_package_with_hash_test as
  procedure test#1 is begin ut.expect(1).to_equal(1); end;
end;';
  end;
  procedure clean_test_with_hash is
    pragma autonomous_transaction;
  begin
    execute immediate 'drop package tst_package_with_hash_test';
  end;

  procedure test_empty_suite_path is
    l_objects_to_run ut3_develop.ut_suite_items;
    l_suite          ut3_develop.ut_suite;
  begin

    --act
    l_objects_to_run := ut3_develop.ut_suite_manager.configure_execution_by_path(ut3_develop.ut_varchar2_list('tst_empty_suite_path'));

    --Assert
    ut.expect(l_objects_to_run.count).to_equal(1);

    l_suite := treat(l_objects_to_run(1) as ut3_develop.ut_suite);

    ut.expect(l_suite.name).to_equal('tst_empty_suite_path');
  end;

  procedure setup_empty_suite_path is
    pragma autonomous_transaction;
  begin
    execute immediate 'create or replace package tst_empty_suite_path as
  --%suite
  --%suitepath

  --%test
  procedure test1;
end;';
    execute immediate 'create or replace package body tst_empty_suite_path as
  procedure test1 is begin ut.expect(1).to_equal(1); end;
end;';
  end;

  procedure clean_empty_suite_path is
    pragma autonomous_transaction;
  begin
    execute immediate 'drop package tst_empty_suite_path';
  end;

  procedure test_pck_with_same_path is
    l_objects_to_run ut3_develop.ut_suite_items;
    l_suite1 ut3_develop.ut_logical_suite;
    l_suite2 ut3_develop.ut_logical_suite;
    l_suite3 ut3_develop.ut_suite;
  begin
    l_objects_to_run := ut3_develop.ut_suite_manager.configure_execution_by_path(ut3_develop.ut_varchar2_list(':test1.test2$.test_package_same_1'));

    --Assert
    ut.expect(l_objects_to_run.count).to_equal(1);

    l_suite1 := treat(l_objects_to_run(1) as ut3_develop.ut_logical_suite);
    ut.expect(l_suite1.name).to_equal('test1');
    ut.expect(l_suite1.items.count).to_equal(1);

    l_suite2 := treat(l_suite1.items(1) as ut3_develop.ut_logical_suite);
    ut.expect(l_suite2.name).to_equal('test2$');
    ut.expect(l_suite2.items.count).to_equal(1);

    l_suite3 := treat(l_suite2.items(1) as ut3_develop.ut_suite);
    ut.expect(l_suite3.name).to_equal('test_package_same_1');
  end;

  procedure setup_pck_with_same_path is
    pragma autonomous_transaction;
  begin
    execute immediate 'create or replace package test_package_same_1 as
  --%suite
  --%suitepath(test1.test2$)

  --%test
  procedure test1;
end;';
    execute immediate 'create or replace package body test_package_same_1 as
  procedure test1 is begin null; end;
end;';
    execute immediate 'create or replace package test_package_same_1_a as
  --%suite
  --%suitepath(test1.test2$)

  --%test
  procedure test1;
end;';
    execute immediate 'create or replace package body test_package_same_1_a as
  procedure test1 is begin null; end;
end;';
  end;

  procedure clean_pck_with_same_path is
    pragma autonomous_transaction;
  begin
    execute immediate 'drop package test_package_same_1';
    execute immediate 'drop package test_package_same_1_a';
  end;

  procedure setup_disabled_pck is
    pragma autonomous_transaction;
  begin
    execute immediate q'[create or replace package test_disabled_floating as
  --%suite

  --%test
  procedure test1;

  --%disabled

  --%test
  procedure test2;

end;]';
  end;

  procedure clean_disabled_pck is
    pragma autonomous_transaction;
  begin
    execute immediate 'drop package test_disabled_floating';
  end;

  procedure disable_suite_floating_annot is
    l_objects_to_run ut3_develop.ut_suite_items;
    l_suite          ut3_develop.ut_suite;
  begin
    --Arrange
    setup_disabled_pck;
    --Act
    l_objects_to_run := ut3_develop.ut_suite_manager.configure_execution_by_path(ut3_develop.ut_varchar2_list('test_disabled_floating'));

    --Assert
    ut.expect(l_objects_to_run.count).to_equal(1);
    l_suite := treat(l_objects_to_run(1) as ut3_develop.ut_suite);
    ut.expect(l_suite.name).to_equal('test_disabled_floating');
    ut.expect(l_suite.get_disabled_flag()).to_be_true();

    clean_disabled_pck;
  end;

  procedure pck_proc_in_ctx_by_name is
    c_path varchar2(100) := sys_context('USERENV', 'CURRENT_USER')||'.test_package_with_ctx.test1';
    l_objects_to_run ut3_develop.ut_suite_items;

    l_test_suite  ut3_develop.ut_logical_suite;
    l_ctx_suite   ut3_develop.ut_logical_suite;
    l_test_proc   ut3_develop.ut_test;
    begin
      --Act
      l_objects_to_run := ut3_develop.ut_suite_manager.configure_execution_by_path(ut3_develop.ut_varchar2_list(c_path));

      --Assert
      ut.expect(l_objects_to_run.count).to_equal(1);

      l_test_suite := treat(l_objects_to_run(1) as ut3_develop.ut_logical_suite);
      ut.expect(l_test_suite.name).to_equal('test_package_with_ctx');
      ut.expect(l_test_suite.items.count).to_equal(1);

      l_ctx_suite := treat(l_test_suite.items(1) as ut3_develop.ut_logical_suite);
      ut.expect(l_ctx_suite.name).to_equal('some_context');
      ut.expect(l_ctx_suite.description).to_equal('Some context description');
      ut.expect(l_ctx_suite.items.count).to_equal(1);

      l_test_proc := treat(l_ctx_suite.items(1) as ut3_develop.ut_test);
      ut.expect(l_test_proc.name).to_equal('test1');
    end;

  procedure pck_proc_in_ctx_by_path is
    c_path varchar2(100) := sys_context('USERENV', 'CURRENT_USER')||':test_package_with_ctx.some_context.test1';
    l_objects_to_run ut3_develop.ut_suite_items;

    l_test_suite  ut3_develop.ut_logical_suite;
    l_ctx_suite   ut3_develop.ut_logical_suite;
    l_test_proc   ut3_develop.ut_test;
    begin
      --Act
      l_objects_to_run := ut3_develop.ut_suite_manager.configure_execution_by_path(ut3_develop.ut_varchar2_list(c_path));

      --Assert
      ut.expect(l_objects_to_run.count).to_equal(1);

      l_test_suite := treat(l_objects_to_run(1) as ut3_develop.ut_logical_suite);
      ut.expect(l_test_suite.name).to_equal('test_package_with_ctx');
      ut.expect(l_test_suite.items.count).to_equal(1);

      l_ctx_suite := treat(l_test_suite.items(1) as ut3_develop.ut_logical_suite);
      ut.expect(l_ctx_suite.name).to_equal('some_context');
      ut.expect(l_ctx_suite.description).to_equal('Some context description');
      ut.expect(l_ctx_suite.items.count).to_equal(1);

      l_test_proc := treat(l_ctx_suite.items(1) as ut3_develop.ut_test);
      ut.expect(l_test_proc.name).to_equal('test1');
    end;

  procedure test_get_schema_ut_packages is
    l_expected  ut3_develop.ut_object_names;
    l_actual    ut3_develop.ut_object_names;
  begin
    l_expected := ut3_develop.ut_object_names(
      ut3_develop.ut_object_name('UT3_DEVELOP','SOME_TEST_PACKAGE')
      );
    l_actual := ut3_tester_helper.run_helper.get_schema_ut_packages('UT3_DEVELOP');

    ut.expect(anydata.convertCollection(l_actual)).to_equal(anydata.convertCollection(l_expected));
  end;
  
  procedure create_ut3_suite is
  begin
    ut3_tester_helper.run_helper.create_ut3_suite();
  end;

  procedure drop_ut3_suite is
    pragma autonomous_transaction;
  begin
    ut3_tester_helper.run_helper.drop_ut3_suite();
  end;

  procedure add_new_long_test_package is
    l_actual    ut3_develop.ut_object_names;
    l_expected_message varchar2(500);
  begin
    l_expected_message := q'[ORA-20217: 'Suitepath exceeds 1000 CHAR on: UT3_DEVELOP.DUMMY_LONG_TEST_PACKAGE,UT3_DEVELOP.DUMMY_LONG_TEST_PACKAGE1'%]';
    l_actual := ut3_tester_helper.run_helper.get_schema_ut_packages('UT3_DEVELOP');
    ut.fail('Expected exception for suitpaths over 1k for two packages');
  exception
    when others then
      ut.expect(dbms_utility.format_error_stack()).to_be_like(l_expected_message);
      ut.expect(SQLCODE).to_equal(ut3_develop.ut_utils.gc_value_too_large);
  end;

  procedure setup_remove_annot_test is
    pragma autonomous_transaction;
  begin
    execute immediate q'[create or replace package test_removing_annotation as
  --%suite

  --%test
  procedure test1;

  --%test
  procedure test2;

end;]';
  end;

  procedure remove_annot_from_test is
    pragma autonomous_transaction;
  begin
    execute immediate q'[create or replace package test_removing_annotation as

  procedure test1;

  procedure test2;

end;]';
  end;

  procedure rem_one_annot_test is
    pragma autonomous_transaction;
  begin
    execute immediate q'[create or replace package test_removing_annotation as
  --%suite

  procedure test1;

  --%test
  procedure test2;

end;]';
    execute immediate q'[create or replace package body test_removing_annotation as

	 procedure test1 is
	  begin
		ut.expect(1).to_equal(1);
	  end;

	 procedure test2 is
	  begin
		ut.expect(1).to_equal(1);
	  end;

end;]';
  end;

  procedure clean_remove_annot_test is
    pragma autonomous_transaction;
  begin
    execute immediate 'drop package test_removing_annotation';
  end;

  procedure test_rem_cache_on_create is
    l_test_report ut3_develop.ut_varchar2_list;
  begin

    select * bulk collect into l_test_report from table(ut3_develop.ut.run(sys_context('USERENV', 'CURRENT_USER')||'.test_removing_annotation'));

    -- drop all tests
    remove_annot_from_test;
    
    begin
      select * bulk collect into l_test_report from table(ut3_develop.ut.run(sys_context('USERENV', 'CURRENT_USER') || '.test_removing_annotation'));
      ut.fail('Expected exception ORA-20204 was not raised');
    exception
      when others then
        ut.expect(sqlerrm).to_be_like('%ORA-20204: Suite package ut3_tester.test_removing_annotation does not exist%');
    end;

  end;

  procedure test_rem_cache_on_crt_anno is
    l_test_report ut3_develop.ut_varchar2_list;
	l_results clob;
  begin

    select * bulk collect into l_test_report from table(ut3_develop.ut.run(sys_context('USERENV', 'CURRENT_USER')||'.test_removing_annotation'));

    -- drop single test
    rem_one_annot_test;
    ut3_develop.ut.run(sys_context('USERENV', 'CURRENT_USER')|| '.test_removing_annotation',a_reporter => ut3_develop.ut_documentation_reporter() );
    l_results :=  ut3_tester_helper.main_helper.get_dbms_output_as_clob();
    --Assert
    ut.expect( l_results ).to_be_like( '%1 tests, 0 failed, 0 errored, 0 disabled, 0 warning(s)%' );

  end;

  procedure test_wild_card_obj_name is
    c_path varchar2(100) := sys_context('USERENV', 'CURRENT_USER')||'.test_package_*';
    l_objects_to_run ut3_develop.ut_suite_items;
    l_test_suite  ut3_develop.ut_logical_suite;
    l_test1_suite  ut3_develop.ut_logical_suite;    
    l_test2_suite ut3_develop.ut_logical_suite;
    l_ctx_suite   ut3_develop.ut_logical_suite;
    l_test_proc   ut3_develop.ut_test;
  begin
  --Act
    l_objects_to_run := ut3_develop.ut_suite_manager.configure_execution_by_path(ut3_develop.ut_varchar2_list(c_path));

  --Assert
    ut.expect(l_objects_to_run.count).to_equal(3);


    for i in 1 .. 3 loop
      l_test_suite := treat(l_objects_to_run(i) as ut3_develop.ut_logical_suite);
      ut.expect(l_test_suite.name in ('test_package_with_ctx','tests', 'tests2')).to_be_true;

      case l_test_suite.name
        when 'test_package_with_ctx' then 
          ut.expect(l_test_suite.items.count).to_equal(1);
          l_ctx_suite:= treat(l_test_suite.items(1) as ut3_develop.ut_logical_suite);
          ut.expect(l_ctx_suite.name).to_equal('some_context');
          ut.expect(l_ctx_suite.description).to_equal('Some context description');
          ut.expect(l_ctx_suite.items.count).to_equal(1);
          l_test_proc := treat(l_ctx_suite.items(1) as ut3_develop.ut_test);
          ut.expect(l_test_proc.name).to_equal('test1');
        when 'tests' then
          l_test1_suite := treat(l_test_suite.items(1) as ut3_develop.ut_logical_suite);
          ut.expect(l_test1_suite.name).to_equal('test_package_1');
          ut.expect(l_test1_suite.items.count).to_equal(3);
          ut.expect(l_test1_suite.rollback_type).to_equal(ut3_develop.ut_utils.gc_rollback_manual);
          l_test2_suite := treat(l_test1_suite.items(1) as ut3_develop.ut_logical_suite);

          ut.expect(l_test2_suite.name).to_equal('test_package_2');
          ut.expect(l_test2_suite.items.count).to_equal(3);
          ut.expect(l_test2_suite.rollback_type).to_equal(ut3_develop.ut_utils.gc_rollback_manual);
        when 'tests2' then
          l_test1_suite := treat(l_test_suite.items(1) as ut3_develop.ut_logical_suite);
          ut.expect(l_test1_suite.name).to_equal('test_package_3');
          ut.expect(l_test1_suite.items.count).to_equal(3);
      end case;

    end loop;
    
  end;
 
 procedure test_wild_card_prc_name is
    c_path varchar2(100) := sys_context('USERENV', 'CURRENT_USER')||'.test_package_1.test*';
    l_objects_to_run ut3_develop.ut_suite_items;
    l_test_suite  ut3_develop.ut_logical_suite;
    l_test1_suite ut3_develop.ut_logical_suite;
    l_test1_proc   ut3_develop.ut_test;
    l_test2_proc   ut3_develop.ut_test;
  begin
  --Act
    l_objects_to_run := ut3_develop.ut_suite_manager.configure_execution_by_path(ut3_develop.ut_varchar2_list(c_path));
   
  --Assert
    ut.expect(l_objects_to_run.count).to_equal(1);
    l_test_suite := treat(l_objects_to_run(1) as ut3_develop.ut_logical_suite);
    ut.expect(l_test_suite.name).to_equal('tests');
    
    l_test1_suite := treat(l_test_suite.items(1) as ut3_develop.ut_logical_suite);
    ut.expect(l_test1_suite.name).to_equal('test_package_1');
    ut.expect(l_test1_suite.items.count).to_equal(2);
    
    l_test1_proc := treat(l_test1_suite.items(1) as ut3_develop.ut_test);
    ut.expect(l_test1_proc.name).to_equal('test1');    
    
    l_test2_proc := treat(l_test1_suite.items(2) as ut3_develop.ut_test);
    ut.expect(l_test2_proc.name).to_equal('test2');       
  end;

  procedure test_wild_card_path_name is
    c_path varchar2(100) := sys_context('USERENV', 'CURRENT_USER')||':tests*';
    l_objects_to_run ut3_develop.ut_suite_items;
    l_test_suite  ut3_develop.ut_logical_suite;
    l_test1_suite  ut3_develop.ut_logical_suite;    
    l_test2_suite ut3_develop.ut_logical_suite; 
    l_ctx_suite   ut3_develop.ut_logical_suite;
    l_test_proc   ut3_develop.ut_test;
  begin
  --Act
    l_objects_to_run := ut3_develop.ut_suite_manager.configure_execution_by_path(ut3_develop.ut_varchar2_list(c_path));

  --Assert
    ut.expect(l_objects_to_run.count).to_equal(2);

    
    for i in 1 .. 2 loop
      l_test_suite := treat(l_objects_to_run(i) as ut3_develop.ut_logical_suite);
      ut.expect(l_test_suite.name in ('tests', 'tests2')).to_be_true;

      case l_test_suite.name
        when 'tests' then
          l_test1_suite := treat(l_test_suite.items(1) as ut3_develop.ut_logical_suite);
          ut.expect(l_test1_suite.name).to_equal('test_package_1');
          ut.expect(l_test1_suite.items.count).to_equal(3);
          
          for i in 1 ..3 loop          
            case l_test1_suite.items(i).self_type 
              when 'UT_SUITE' then
                l_test2_suite := treat(l_test1_suite.items(i) as ut3_develop.ut_logical_suite);
                ut.expect(l_test2_suite.name).to_equal('test_package_2');
                ut.expect(l_test2_suite.items.count).to_equal(3);

                l_test_proc := treat(l_test2_suite.items(1) as ut3_develop.ut_test);
                ut.expect(l_test_proc.name in ('test1', 'test2','context_test')).to_be_true;
                
                l_test_proc := treat(l_test2_suite.items(2) as ut3_develop.ut_test);
                ut.expect(l_test_proc.name in ('test1', 'test2','context_test')).to_be_true;
                
                l_test_proc := treat(l_test2_suite.items(3) as ut3_develop.ut_test);
                ut.expect(l_test_proc.name in ('test1', 'test2','context_test')).to_be_true;  
                
              when 'UT_TEST' then
                l_test_proc := treat(l_test1_suite.items(i) as ut3_develop.ut_test);
                ut.expect(l_test_proc.name in ('test1', 'test2')).to_be_true;
            end case;
          end loop;         
        when 'tests2' then
          ut.expect(l_test_suite.items.count).to_equal(1);
          l_test1_suite := treat(l_test_suite.items(1) as ut3_develop.ut_logical_suite);
          ut.expect(l_test1_suite.name).to_equal('test_package_3');
          ut.expect(l_test1_suite.items.count).to_equal(3);
          for i in 1 .. 3 loop
            l_test_proc := treat(l_test1_suite.items(i) as ut3_develop.ut_test);
            ut.expect(l_test_proc.name in ('test1', 'test2','disabled_test')).to_be_true;
          end loop;  
      end case;

    end loop;

  end;

  procedure test_wild_card_front_obj_name is
    c_path varchar2(100) := sys_context('USERENV', 'CURRENT_USER')||'.*_frontwildcard';
    l_objects_to_run ut3_develop.ut_suite_items;
    l_test_suite  ut3_develop.ut_logical_suite;
    l_test1_suite  ut3_develop.ut_logical_suite;
    l_test1_proc   ut3_develop.ut_test;
    l_test2_proc   ut3_develop.ut_test;
  begin
  --Act
    l_objects_to_run := ut3_develop.ut_suite_manager.configure_execution_by_path(ut3_develop.ut_varchar2_list(c_path));

  --Assert
    ut.expect(l_objects_to_run.count).to_equal(1);
    l_test_suite := treat(l_objects_to_run(1) as ut3_develop.ut_logical_suite);
    ut.expect(l_test_suite.name).to_equal('front_wildcard');
    ut.expect(l_test_suite.items.count).to_equal(2);

    for i in 1 .. 2 loop
      l_test1_suite := treat(l_test_suite.items(i) as ut3_develop.ut_logical_suite);
      case l_test1_suite.name
        when 'test1_frontwildcard' then 
          ut.expect(l_test1_suite.items.count).to_equal(2);
          l_test1_proc := treat(l_test1_suite.items(1) as ut3_develop.ut_test);
          ut.expect(l_test1_proc.name).to_equal('first_test');
          l_test2_proc := treat(l_test1_suite.items(2) as ut3_develop.ut_test);
          ut.expect(l_test2_proc.name).to_equal('second_test');               
        when 'test2_frontwildcard' then
          ut.expect(l_test1_suite.items.count).to_equal(1);
          l_test1_proc := treat(l_test1_suite.items(1) as ut3_develop.ut_test);
          ut.expect(l_test1_proc.name).to_equal('first_test');
      end case;

    end loop;
  end;

  procedure test_wild_card_front_prc_name is
    c_path varchar2(100) := sys_context('USERENV', 'CURRENT_USER')||'.test1_frontwildcard.*_test';
    l_objects_to_run ut3_develop.ut_suite_items;
    l_test_suite  ut3_develop.ut_logical_suite;
    l_test1_suite ut3_develop.ut_logical_suite;
    l_test1_proc   ut3_develop.ut_test;
    l_test2_proc   ut3_develop.ut_test;
  begin
  --Act
    l_objects_to_run := ut3_develop.ut_suite_manager.configure_execution_by_path(ut3_develop.ut_varchar2_list(c_path));
   
  --Assert
    ut.expect(l_objects_to_run.count).to_equal(1);
    l_test_suite := treat(l_objects_to_run(1) as ut3_develop.ut_logical_suite);
    ut.expect(l_test_suite.name).to_equal('front_wildcard');
    
    l_test1_suite := treat(l_test_suite.items(1) as ut3_develop.ut_logical_suite);
    ut.expect(l_test1_suite.name).to_equal('test1_frontwildcard');
    ut.expect(l_test1_suite.items.count).to_equal(2);
    
    l_test1_proc := treat(l_test1_suite.items(1) as ut3_develop.ut_test);
    ut.expect(l_test1_proc.name).to_equal('first_test');    
    
    l_test2_proc := treat(l_test1_suite.items(2) as ut3_develop.ut_test);
    ut.expect(l_test2_proc.name).to_equal('second_test');       
  end;  

  procedure test_wild_card_front_path_name is
    c_path varchar2(100) := sys_context('USERENV', 'CURRENT_USER')||':*_wildcard';
    l_objects_to_run ut3_develop.ut_suite_items;
    l_test_suite  ut3_develop.ut_logical_suite;
    l_test1_suite  ut3_develop.ut_logical_suite;
    l_test1_proc   ut3_develop.ut_test;
    l_test2_proc   ut3_develop.ut_test;
  begin
  --Act
    l_objects_to_run := ut3_develop.ut_suite_manager.configure_execution_by_path(ut3_develop.ut_varchar2_list(c_path));

  --Assert
    ut.expect(l_objects_to_run.count).to_equal(1);
    l_test_suite := treat(l_objects_to_run(1) as ut3_develop.ut_logical_suite);
    ut.expect(l_test_suite.name).to_equal('front_wildcard');
    ut.expect(l_test_suite.items.count).to_equal(2);

    for i in 1 .. 2 loop
      l_test1_suite := treat(l_test_suite.items(i) as ut3_develop.ut_logical_suite);
      case l_test1_suite.name
        when 'test1_frontwildcard' then 
          ut.expect(l_test1_suite.items.count).to_equal(2);
          l_test1_proc := treat(l_test1_suite.items(1) as ut3_develop.ut_test);
          ut.expect(l_test1_proc.name).to_equal('first_test');
          l_test2_proc := treat(l_test1_suite.items(2) as ut3_develop.ut_test);
          ut.expect(l_test2_proc.name).to_equal('second_test');               
        when 'test2_frontwildcard' then
          ut.expect(l_test1_suite.items.count).to_equal(1);
          l_test1_proc := treat(l_test1_suite.items(1) as ut3_develop.ut_test);
          ut.expect(l_test1_proc.name).to_equal('first_test');
      end case;

    end loop;
  end;

  procedure test_wild_card_mid_obj_name is
    c_path varchar2(100) := sys_context('USERENV', 'CURRENT_USER')||'.middle_*_wildcard';
    l_objects_to_run ut3_develop.ut_suite_items;
    l_test_suite  ut3_develop.ut_logical_suite;
    l_test1_suite  ut3_develop.ut_logical_suite;
    l_test1_proc   ut3_develop.ut_test;
    l_test2_proc   ut3_develop.ut_test;
  begin
  --Act
    l_objects_to_run := ut3_develop.ut_suite_manager.configure_execution_by_path(ut3_develop.ut_varchar2_list(c_path));

  --Assert
    ut.expect(l_objects_to_run.count).to_equal(1);
    l_test_suite := treat(l_objects_to_run(1) as ut3_develop.ut_logical_suite);
    ut.expect(l_test_suite.name).to_equal('wild_middle_card');
    ut.expect(l_test_suite.items.count).to_equal(2);

    for i in 1 .. 2 loop
      l_test1_suite := treat(l_test_suite.items(i) as ut3_develop.ut_logical_suite);
      case l_test1_suite.name
        when 'middle_test1_wildcard' then 
          ut.expect(l_test1_suite.items.count).to_equal(2);
          l_test1_proc := treat(l_test1_suite.items(1) as ut3_develop.ut_test);
          ut.expect(l_test1_proc.name).to_equal('middle_first_test');
          l_test2_proc := treat(l_test1_suite.items(2) as ut3_develop.ut_test);
          ut.expect(l_test2_proc.name).to_equal('middle_second_test');               
        when 'middle_test2_wildcard' then
          ut.expect(l_test1_suite.items.count).to_equal(1);
          l_test1_proc := treat(l_test1_suite.items(1) as ut3_develop.ut_test);
          ut.expect(l_test1_proc.name).to_equal('middle_first_test');
      end case;

    end loop;
  end;

  procedure test_wild_card_mid_prc_name is
    c_path varchar2(100) := sys_context('USERENV', 'CURRENT_USER')||'.middle_test1_wildcard.middle_*_test';
    l_objects_to_run ut3_develop.ut_suite_items;
    l_test_suite  ut3_develop.ut_logical_suite;
    l_test1_suite ut3_develop.ut_logical_suite;
    l_test1_proc   ut3_develop.ut_test;
    l_test2_proc   ut3_develop.ut_test;
  begin
  --Act
    l_objects_to_run := ut3_develop.ut_suite_manager.configure_execution_by_path(ut3_develop.ut_varchar2_list(c_path));
   
  --Assert
    ut.expect(l_objects_to_run.count).to_equal(1);
    l_test_suite := treat(l_objects_to_run(1) as ut3_develop.ut_logical_suite);
    ut.expect(l_test_suite.name).to_equal('wild_middle_card');
    
    l_test1_suite := treat(l_test_suite.items(1) as ut3_develop.ut_logical_suite);
    ut.expect(l_test1_suite.name).to_equal('middle_test1_wildcard');
    ut.expect(l_test1_suite.items.count).to_equal(2);
    
    l_test1_proc := treat(l_test1_suite.items(1) as ut3_develop.ut_test);
    ut.expect(l_test1_proc.name).to_equal('middle_first_test');    
    
    l_test2_proc := treat(l_test1_suite.items(2) as ut3_develop.ut_test);
    ut.expect(l_test2_proc.name).to_equal('middle_second_test');       
  end;  

  procedure test_wild_card_mid_path_name is
    c_path varchar2(100) := sys_context('USERENV', 'CURRENT_USER')||':wild_*card';
    l_objects_to_run ut3_develop.ut_suite_items;
    l_test_suite  ut3_develop.ut_logical_suite;
    l_test1_suite  ut3_develop.ut_logical_suite;
    l_test1_proc   ut3_develop.ut_test;
    l_test2_proc   ut3_develop.ut_test;
  begin
  --Act
    l_objects_to_run := ut3_develop.ut_suite_manager.configure_execution_by_path(ut3_develop.ut_varchar2_list(c_path));

  --Assert
    ut.expect(l_objects_to_run.count).to_equal(1);
    l_test_suite := treat(l_objects_to_run(1) as ut3_develop.ut_logical_suite);
    ut.expect(l_test_suite.name).to_equal('wild_middle_card');
    ut.expect(l_test_suite.items.count).to_equal(2);

    for i in 1 .. 2 loop
      l_test1_suite := treat(l_test_suite.items(i) as ut3_develop.ut_logical_suite);
      case l_test1_suite.name
        when 'middle_test1_wildcard' then 
          ut.expect(l_test1_suite.items.count).to_equal(2);
          l_test1_proc := treat(l_test1_suite.items(1) as ut3_develop.ut_test);
          ut.expect(l_test1_proc.name).to_equal('middle_first_test');
          l_test2_proc := treat(l_test1_suite.items(2) as ut3_develop.ut_test);
          ut.expect(l_test2_proc.name).to_equal('middle_second_test');               
        when 'middle_test2_wildcard' then
          ut.expect(l_test1_suite.items.count).to_equal(1);
          l_test1_proc := treat(l_test1_suite.items(1) as ut3_develop.ut_test);
          ut.expect(l_test1_proc.name).to_equal('middle_first_test');
      end case;

    end loop;
  end;

  procedure test_wild_card_mul_obj_name is
    c_path varchar2(100) := sys_context('USERENV', 'CURRENT_USER')||'.*_multi_*card';
    l_objects_to_run ut3_develop.ut_suite_items;
    l_test_suite  ut3_develop.ut_logical_suite;
    l_test1_suite  ut3_develop.ut_logical_suite;
    l_test1_proc   ut3_develop.ut_test;
    l_test2_proc   ut3_develop.ut_test;
  begin
  --Act
    l_objects_to_run := ut3_develop.ut_suite_manager.configure_execution_by_path(ut3_develop.ut_varchar2_list(c_path));

  --Assert
    ut.expect(l_objects_to_run.count).to_equal(1);
    l_test_suite := treat(l_objects_to_run(1) as ut3_develop.ut_logical_suite);
    ut.expect(l_test_suite.name).to_equal('wildcard_multi_asterisks');
    ut.expect(l_test_suite.items.count).to_equal(2);

    for i in 1 .. 2 loop
      l_test1_suite := treat(l_test_suite.items(i) as ut3_develop.ut_logical_suite);
      case l_test1_suite.name
        when 'test1_multi_wildcard' then 
          ut.expect(l_test1_suite.items.count).to_equal(2);
          l_test1_proc := treat(l_test1_suite.items(1) as ut3_develop.ut_test);
          ut.expect(l_test1_proc.name).to_equal('first_multi_test1');
          l_test2_proc := treat(l_test1_suite.items(2) as ut3_develop.ut_test);
          ut.expect(l_test2_proc.name).to_equal('second_multi_test2');               
        when 'test2_multi_wildcard' then
          ut.expect(l_test1_suite.items.count).to_equal(1);
          l_test1_proc := treat(l_test1_suite.items(1) as ut3_develop.ut_test);
          ut.expect(l_test1_proc.name).to_equal('first_multi_test1');
      end case;

    end loop;
  end;

  procedure test_wild_card_mul_prc_name is
    c_path varchar2(100) := sys_context('USERENV', 'CURRENT_USER')||'.test1_multi_wildcard.*_multi_*';
    l_objects_to_run ut3_develop.ut_suite_items;
    l_test_suite  ut3_develop.ut_logical_suite;
    l_test1_suite ut3_develop.ut_logical_suite;
    l_test1_proc   ut3_develop.ut_test;
    l_test2_proc   ut3_develop.ut_test;
  begin
  --Act
    l_objects_to_run := ut3_develop.ut_suite_manager.configure_execution_by_path(ut3_develop.ut_varchar2_list(c_path));
   
  --Assert
    ut.expect(l_objects_to_run.count).to_equal(1);
    l_test_suite := treat(l_objects_to_run(1) as ut3_develop.ut_logical_suite);
    ut.expect(l_test_suite.name).to_equal('wildcard_multi_asterisks');
    
    l_test1_suite := treat(l_test_suite.items(1) as ut3_develop.ut_logical_suite);
    ut.expect(l_test1_suite.name).to_equal('test1_multi_wildcard');
    ut.expect(l_test1_suite.items.count).to_equal(2);
    
    l_test1_proc := treat(l_test1_suite.items(1) as ut3_develop.ut_test);
    ut.expect(l_test1_proc.name).to_equal('first_multi_test1');    
    
    l_test2_proc := treat(l_test1_suite.items(2) as ut3_develop.ut_test);
    ut.expect(l_test2_proc.name).to_equal('second_multi_test2');       
  end;  

  procedure test_wild_card_mul_path_name is
    c_path varchar2(100) := sys_context('USERENV', 'CURRENT_USER')||':wild*_multi_*risks';
    l_objects_to_run ut3_develop.ut_suite_items;
    l_test_suite  ut3_develop.ut_logical_suite;
    l_test1_suite  ut3_develop.ut_logical_suite;
    l_test1_proc   ut3_develop.ut_test;
    l_test2_proc   ut3_develop.ut_test;
  begin
  --Act
    l_objects_to_run := ut3_develop.ut_suite_manager.configure_execution_by_path(ut3_develop.ut_varchar2_list(c_path));

  --Assert
    ut.expect(l_objects_to_run.count).to_equal(1);
    l_test_suite := treat(l_objects_to_run(1) as ut3_develop.ut_logical_suite);
    ut.expect(l_test_suite.name).to_equal('wildcard_multi_asterisks');
    ut.expect(l_test_suite.items.count).to_equal(2);

    for i in 1 .. 2 loop
      l_test1_suite := treat(l_test_suite.items(i) as ut3_develop.ut_logical_suite);
      case l_test1_suite.name
        when 'test1_multi_wildcard' then 
          ut.expect(l_test1_suite.items.count).to_equal(2);
          l_test1_proc := treat(l_test1_suite.items(1) as ut3_develop.ut_test);
          ut.expect(l_test1_proc.name).to_equal('first_multi_test1');
          l_test2_proc := treat(l_test1_suite.items(2) as ut3_develop.ut_test);
          ut.expect(l_test2_proc.name).to_equal('second_multi_test2');               
        when 'test2_multi_wildcard' then
          ut.expect(l_test1_suite.items.count).to_equal(1);
          l_test1_proc := treat(l_test1_suite.items(1) as ut3_develop.ut_test);
          ut.expect(l_test1_proc.name).to_equal('first_multi_test1');
      end case;

    end loop;
  end;

  procedure tst_wild_card_mul_lv_path_name is
    c_path varchar2(100) := sys_context('USERENV', 'CURRENT_USER')||':wild*_multi_*risks.*_multi_wildcard.*_multi_test1';
    l_objects_to_run ut3_develop.ut_suite_items;
    l_test_suite  ut3_develop.ut_logical_suite;
    l_test1_suite  ut3_develop.ut_logical_suite;
    l_test1_proc   ut3_develop.ut_test;
    l_test2_proc   ut3_develop.ut_test;
  begin
  --Act
    l_objects_to_run := ut3_develop.ut_suite_manager.configure_execution_by_path(ut3_develop.ut_varchar2_list(c_path));

  --Assert
    ut.expect(l_objects_to_run.count).to_equal(1);
    l_test_suite := treat(l_objects_to_run(1) as ut3_develop.ut_logical_suite);
    ut.expect(l_test_suite.name).to_equal('wildcard_multi_asterisks');
    ut.expect(l_test_suite.items.count).to_equal(2);

    for i in 1 .. 2 loop
      l_test1_suite := treat(l_test_suite.items(i) as ut3_develop.ut_logical_suite);
      case l_test1_suite.name
        when 'test1_multi_wildcard' then 
          ut.expect(l_test1_suite.items.count).to_equal(1);
          l_test1_proc := treat(l_test1_suite.items(1) as ut3_develop.ut_test);
          ut.expect(l_test1_proc.name).to_equal('first_multi_test1');              
        when 'test2_multi_wildcard' then
          ut.expect(l_test1_suite.items.count).to_equal(1);
          l_test1_proc := treat(l_test1_suite.items(1) as ut3_develop.ut_test);
          ut.expect(l_test1_proc.name).to_equal('first_multi_test1');
      end case;

    end loop;
  end;

  --%test(Path validation does not fail on Estonian NLS_SORT - fix #1252)
  /*
    Names that differ only where a "_" or "." is:
    tst_char_a / tstxchar_a, test_a / testxa, chars.sub_a / chars.subxa, chars.sub / chars_sub
  */
  procedure create_char_test_packages is
    pragma autonomous_transaction;
  begin
    execute immediate q'[create or replace package tst_char_a is
      --%suite
      --%suitepath(chars.sub_a)

      --%test
      procedure test_a;

      --%test
      procedure testxa;
    end;]';
    execute immediate q'[create or replace package tstxchar_a is
      --%suite
      --%suitepath(chars.subxa)

      --%test
      procedure test_a;
    end;]';
    execute immediate q'[create or replace package tst_char_b is
      --%suite
      --%suitepath(chars_sub)

      --%test
      procedure test_b;
    end;]';
  end;

  procedure drop_char_test_packages is
    pragma autonomous_transaction;
  begin
    execute immediate 'drop package tst_char_a';
    execute immediate 'drop package tstxchar_a';
    execute immediate 'drop package tst_char_b';
  end;

  --returns the paths of all tests, sorted and separated by commas
  function get_test_paths(a_items ut3_develop.ut_suite_items) return varchar2 is
    l_paths ut3_develop.ut_varchar2_list := ut3_develop.ut_varchar2_list();
    l_result varchar2(32767);

    procedure add_test_paths(a_suite_items ut3_develop.ut_suite_items) is
    begin
      for i in 1 .. a_suite_items.count loop
        if a_suite_items(i) is of (ut3_develop.ut_test) then
          l_paths.extend;
          l_paths(l_paths.last) := a_suite_items(i).path;
        else
          add_test_paths(treat(a_suite_items(i) as ut3_develop.ut_logical_suite).items);
        end if;
      end loop;
    end;
  begin
    add_test_paths(a_items);
    select listagg(column_value, ',') within group (order by column_value) into l_result from table(l_paths);
    return l_result;
  end;

  procedure underscore_in_package_name is
    l_objects_to_run ut3_develop.ut_suite_items;
  begin
    --Act
    l_objects_to_run := ut3_develop.ut_suite_manager.configure_execution_by_path(
      ut3_develop.ut_varchar2_list(sys_context('USERENV', 'CURRENT_USER')||'.tst_char_a')
    );
    --Assert
    ut.expect(get_test_paths(l_objects_to_run)).to_equal('chars.sub_a.tst_char_a.test_a,chars.sub_a.tst_char_a.testxa');
  end;

  procedure underscore_in_procedure_name is
    l_objects_to_run ut3_develop.ut_suite_items;
  begin
    --Act
    l_objects_to_run := ut3_develop.ut_suite_manager.configure_execution_by_path(
      ut3_develop.ut_varchar2_list(sys_context('USERENV', 'CURRENT_USER')||'.tst_char_a.test_a')
    );
    --Assert
    ut.expect(get_test_paths(l_objects_to_run)).to_equal('chars.sub_a.tst_char_a.test_a');
  end;

  procedure underscore_in_suitepath is
    l_objects_to_run ut3_develop.ut_suite_items;
  begin
    --Act
    l_objects_to_run := ut3_develop.ut_suite_manager.configure_execution_by_path(
      ut3_develop.ut_varchar2_list(sys_context('USERENV', 'CURRENT_USER')||':chars.sub_a')
    );
    --Assert
    ut.expect(get_test_paths(l_objects_to_run)).to_equal('chars.sub_a.tst_char_a.test_a,chars.sub_a.tst_char_a.testxa');
  end;

  procedure dot_in_suitepath_wildcard is
    l_objects_to_run ut3_develop.ut_suite_items;
  begin
    --Act
    l_objects_to_run := ut3_develop.ut_suite_manager.configure_execution_by_path(
      ut3_develop.ut_varchar2_list(sys_context('USERENV', 'CURRENT_USER')||':chars.sub*')
    );
    --Assert
    ut.expect(get_test_paths(l_objects_to_run)).to_equal(
      'chars.sub_a.tst_char_a.test_a,chars.sub_a.tst_char_a.testxa,chars.subxa.tstxchar_a.test_a'
    );
  end;

  procedure path_validate_nls_sort is
    l_schema_names   ut3_develop.ut_varchar2_rows;
  begin
    --Arrange
    execute immediate q'[alter session set nls_sort='estonian']';
    --Act
    l_schema_names := ut3_develop.ut_suite_manager.get_schema_names(ut3_develop.ut_varchar2_list('ut3'));
    --Asseert
    ut.expect(sqlcode).to_equal(0);
  end;


  procedure reset_nls_sort is
  begin
    execute immediate q'[alter session set nls_sort='binary']';
  end;
end test_suite_manager;
/
