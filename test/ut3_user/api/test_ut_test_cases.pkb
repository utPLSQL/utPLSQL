create or replace package body test_ut_test_cases is

  g_time_zone          varchar2(100);
  g_nls_parameters     ut3_develop.ut_key_value_pairs;

  c_discount_cases constant varchar2(4000) :=
    'Discount for REGULAR customer with order total 500 on 2026-03-15T14:30:00 is 0.05' || chr(10) ||
    'Discount for REGULAR customer with order total 1000 on 2026-04-01T09:00:00 is 0.1' || chr(10) ||
    'Discount for VIP customer with order total 50 on 2026-03-20T10:00:00 is 0.25' || chr(10) ||
    'Discount for REGULAR customer with order total null on 2026-02-28T23:59:59 is 0';

  -- the spec and body of a suite with the example of discussion #1326; a_annotations, a_spec and a_body make the variants
  procedure create_discount_suite(a_name varchar2, a_annotations varchar2, a_spec varchar2 := null, a_body varchar2 := null) is
  begin
    execute immediate replace(replace(replace(q'~create or replace package <name> as

  --%suite(Discount calculation)

  --%test(Discount for {a_customer_type} customer with order total {a_order_total} on {a_order_date} is {a_expected})
<annotations>
  procedure discount_by_customer_type(
    a_order_total   number,
    a_customer_type varchar2,
    a_order_date    date,
    a_promo_start   timestamp,
    a_promo_end     timestamp with time zone,
    a_expected      number
  );
<spec>
end;~', '<name>', a_name), '<annotations>', a_annotations), '<spec>', a_spec);
    execute immediate replace(replace(q'~create or replace package body <name> as

  procedure discount_by_customer_type(
    a_order_total   number,
    a_customer_type varchar2,
    a_order_date    date,
    a_promo_start   timestamp,
    a_promo_end     timestamp with time zone,
    a_expected      number
  ) is
  begin
    ut3_develop.ut.expect(
      get_discount(a_order_total, a_customer_type, a_order_date, a_promo_start, a_promo_end)
    ).to_equal( a_expected );
  end;
<body>
end;~', '<name>', a_name), '<body>', a_body);
  end;

  procedure create_test_case_suites is
    pragma autonomous_transaction;
  begin
    execute immediate 'create or replace type test_case_pair force as object (amount number, half number)';
    execute immediate 'create or replace type test_case_numbers force as table of number';
    execute immediate 'create table test_case_rows (a_amount number, a_half number)';
    -- the rows a --%testcasesource function reads exist before the run
    execute immediate 'create table test_case_source_rows (a_amount number, a_half number)';
    execute immediate 'insert into test_case_source_rows values (10, 5)';
    execute immediate 'insert into test_case_source_rows values (3, 2)';
    execute immediate 'insert into test_case_source_rows values (4, 2)';
    commit;

    execute immediate q'~create or replace function get_discount(
  a_order_total   number,
  a_customer_type varchar2,
  a_order_date    date,
  a_promo_start   timestamp,
  a_promo_end     timestamp with time zone
) return number is
  l_discount number;
begin
  if a_customer_type = 'VIP' then
    l_discount := 0.2;
  elsif a_customer_type = 'REGULAR' then
    l_discount := case when a_order_total >= 1000 then 0.1 else 0 end;
  else
    raise_application_error(-20001, 'Unknown customer type: ' || a_customer_type);
  end if;
  if a_order_date >= a_promo_start and a_order_date < a_promo_end then
    l_discount := l_discount + 0.05;
  end if;
  return l_discount;
end;~';

    create_discount_suite(
      'tc_discount_json',
      q'~  --%testcase([500, "REGULAR", "2026-03-15T14:30:00", "2026-03-01T00:00:00.000000", "2026-03-31T23:59:59.999999+02:00", 0.05])
  --%testcase([1000, "REGULAR", "2026-04-01T09:00:00", "2026-03-01T00:00:00.000000", "2026-03-31T23:59:59.999999+02:00", 0.1])
  --%testcase({"a_order_total": 50, "a_customer_type": "VIP", "a_order_date": "2026-03-20T10:00:00", "a_promo_start": "2026-03-01T00:00:00.000000", "a_promo_end": "2026-03-31T23:59:59.999999-05:00", "a_expected": 0.25})
  --%testcase({"a_order_total": null, "a_customer_type": "REGULAR", "a_order_date": "2026-02-28T23:59:59", "a_promo_start": "2026-03-01T00:00:00.000000", "a_promo_end": "2026-03-31T23:59:59.999999+02:00", "a_expected": 0})~'
    );
    create_discount_suite(
      'tc_discount_source',
      '  --%testcasesource(discount_cases)',
      '  function discount_cases return json_array_t;',
      q'~
  function discount_cases return json_array_t is
  begin
    return json_array_t(q'[
      [
        [500, "REGULAR", "2026-03-15T14:30:00", "2026-03-01T00:00:00.000000", "2026-03-31T23:59:59.999999+02:00", 0.05],
        [1000, "REGULAR", "2026-04-01T09:00:00", "2026-03-01T00:00:00.000000", "2026-03-31T23:59:59.999999+02:00", 0.1],
        {
          "a_order_total": 50,
          "a_customer_type": "VIP",
          "a_order_date": "2026-03-20T10:00:00",
          "a_promo_start": "2026-03-01T00:00:00.000000",
          "a_promo_end": "2026-03-31T23:59:59.999999-05:00",
          "a_expected": 0.25
        },
        {
          "a_order_total": null,
          "a_customer_type": "REGULAR",
          "a_order_date": "2026-02-28T23:59:59",
          "a_promo_start": "2026-03-01T00:00:00.000000",
          "a_promo_end": "2026-03-31T23:59:59.999999+02:00",
          "a_expected": 0
        }
      ]
    ]');
  end;~'
    );

    execute immediate q'~create or replace package tc_inline as
  --%suite(Inline test cases)

  --%test(Half of {a_amount} is {a_half})
  --%testcase([2000, 1000])
  --%testcase({"a_half": 5, "a_amount": 10})
  --%testcase([3, 2])
  --%testcase({"A_AMOUNT": 8, "a_half": 4})
  --%testcase([1, 1])
  procedure half(a_amount number, a_half number);

  --%test(Text {1})
  --%testcase({"a_text": "it's \"quoted\"", "a_case": 1})
  --%testcase(["it's \"quoted\"", 2])
  --%testcase(["~' || unistr('\00e4\00f6\00fc\20ac') || q'~", 3])
  --%testcase(["\u00e4\u00f6\u00fc\u20ac", 4])
  procedure strings(a_text varchar2, a_case number);

  --%test(Default for {a_required})
  --%testcase({"a_required": 1})
  --%testcase({"A_REQUIRED": 2})
  --%testcase([3])
  procedure defaults(a_required number, a_optional varchar2 := 'default');

  --%test(Conversions)
  --%testcase(["0.05", 5])
  procedure conversions(a_number number, a_text varchar2);

  --%test(Flag {a_flag} is {a_label})
  --%testcase([true, "yes"])
  --%testcase({"a_flag": false, "a_label": "no"})
  --%testcase([null, "null"])
  --%testcase(["yes", "error"])
  procedure booleans(a_flag boolean, a_label varchar2);

  --%test(Objects)
  --%testcase([{"amount": 8, "half": 4}, [1, 2, 3]])
  --%testcase([{"AMOUNT": 6, "HALF": 3}, [1]])
  --%testcase([null, null])
  --%testcase([{"amount": 8}, [1]])
  --%testcase([{"amount": 8, "halfx": 4}, [1]])
  --%testcase([{"amount": 8, "half": 4}, 5])
  procedure objects(a_pair test_case_pair, a_numbers test_case_numbers);

  --%test(Unsupported type)
  --%testcase(["<a/>"])
  procedure unsupported(a_xml xmltype);

  --%test(Overloaded)
  --%testcase([1])
  procedure overloaded(a number);
  procedure overloaded(a varchar2, b number);

  --%test(Arguments that don't fit)
  --%testcase([{"amount": 1, "half": 1}])
  --%testcase([1])
  --%testcase([{"amount": "x", "half": 1}])
  procedure arguments_dont_fit(a_pair test_case_pair);

  --%test(Conversion and throws {1})
  --%throws(-1722, -3302, -6502)
  --%testcase(["abc"])
  --%testcase([1])
  procedure conversion_throws(a_value number);

  --%test(Not JSON)
  --%testcase(1, 2)
  --%testcase([1, 2])
  --%testcase([1, 2)
  procedure not_json(a_first number, a_second number);

  --%test(Half of {a_amount} is {a_half})
  --%testcase([8, 4, "extra"])
  --%testcase({"a_amount": 6, "a_half": 3, "note": "six", "a_amount2": 1})
  procedure extras(a_amount number, a_half number);

  --%test(Duplicate {a_value})
  --%testcase([1])
  --%testcase([1])
  procedure duplicates(a_value number);

  --%test(Not existing {reference})
  --%testcase([4, 2])
  procedure unknown_placeholder(a_amount number, a_half number);

  --%test(Injection {1})
  --%testcase({"a_text": "'); delete from test_case_rows; --", "a_text'); delete from test_case_rows; --": 1})
  --%testcase(["x' || 'y"])
  --%testcase({"A_TEXT\"); delete from test_case_rows; --": 1, "a_text": "z"})
  procedure injection(a_text varchar2);

  --%test(Quoted parameter {1})
  --%testcase({"a'B": 1})
  --%testcase([1])
  procedure quoted_parameter("a'B" number);

  --%test(More types)
  --%testcase([1.5, "n\u00e4", "P1DT2H", "P1Y2M", "0AFF", "long text"])
  procedure more_types(a_double binary_double, a_national nvarchar2, a_ds interval day to second, a_ym interval year to month, a_raw raw, a_clob clob);

  --%test
  --%testcase([4, 2])
  procedure no_description(a_amount number, a_half number);

  --%test(Integers {1})
  --%testcase([1, 2, 3, 4, 5])
  --%testcase(["-1", 0, 1, -5, 6])
  procedure integers(a_pls pls_integer, a_natural natural, a_positive positive, a_simple simple_integer, a_binary binary_integer);

  --%test(No parameters)
  --%testcase([])
  --%testcase([1])
  procedure no_parameters;

  type t_record is record (a number);
  type t_numbers is table of number;

  --%test(Record parameter)
  --%testcase([{"a": 1}])
  procedure record_parameter(a_record t_record);

  --%test(Package collection parameter)
  --%testcase([[1, 2]])
  procedure package_collection_parameter(a_numbers t_numbers);

  --%test(JSON object parameter)
  --%testcase([{"a": 1}])
  procedure json_object_parameter(a_object json_object_t);

  --%test(BLOB parameter)
  --%testcase(["0AFF"])
  procedure blob_parameter(a_blob blob);
end;~';
    execute immediate q'~create or replace package body tc_inline as
  procedure half(a_amount number, a_half number) is
  begin
    ut3_develop.ut.expect(a_amount / 2).to_equal(a_half);
  end;
  procedure strings(a_text varchar2, a_case number) is
  begin
    ut3_develop.ut.expect(a_text).to_equal(case when a_case <= 2 then 'it''s "quoted"' else unistr('\00e4\00f6\00fc\20ac') end);
  end;
  procedure defaults(a_required number, a_optional varchar2 := 'default') is
  begin
    ut3_develop.ut.expect(a_required).to_be_not_null();
    ut3_develop.ut.expect(a_optional).to_equal('default');
  end;
  procedure conversions(a_number number, a_text varchar2) is
  begin
    ut3_develop.ut.expect(a_number).to_equal(0.05);
    ut3_develop.ut.expect(a_text).to_equal('5');
  end;
  procedure booleans(a_flag boolean, a_label varchar2) is
  begin
    ut3_develop.ut.expect(case when a_flag then 'yes' when not a_flag then 'no' else 'null' end).to_equal(a_label);
  end;
  procedure objects(a_pair test_case_pair, a_numbers test_case_numbers) is
  begin
    if a_pair is null then
      ut3_develop.ut.expect(a_numbers is null).to_be_true();
    else
      ut3_develop.ut.expect(a_pair.amount / 2).to_equal(a_pair.half);
      ut3_develop.ut.expect(a_numbers.count).to_equal(a_pair.amount - 5);
    end if;
  end;
  procedure unsupported(a_xml xmltype) is
  begin
    null;
  end;
  procedure not_json(a_first number, a_second number) is
  begin
    ut3_develop.ut.expect(a_second).to_equal(2);
  end;
  procedure overloaded(a number) is
  begin
    null;
  end;
  procedure overloaded(a varchar2, b number) is
  begin
    null;
  end;
  procedure arguments_dont_fit(a_pair test_case_pair) is
  begin
    ut3_develop.ut.expect(a_pair.amount).to_equal(1);
  end;
  procedure conversion_throws(a_value number) is
  begin
    raise value_error;
  end;
  procedure extras(a_amount number, a_half number) is
  begin
    ut3_develop.ut.expect(a_amount / 2).to_equal(a_half);
  end;
  procedure duplicates(a_value number) is
  begin
    ut3_develop.ut.expect(a_value).to_equal(1);
  end;
  procedure unknown_placeholder(a_amount number, a_half number) is
  begin
    ut3_develop.ut.expect(a_amount / 2).to_equal(a_half);
  end;
  procedure injection(a_text varchar2) is
  begin
    ut3_develop.ut.expect(a_text).to_be_not_null();
    ut3_develop.ut.expect(a_text in ('''); delete from test_case_rows; --', 'x'' || ''y', 'z')).to_be_true();
  end;
  procedure quoted_parameter("a'B" number) is
  begin
    ut3_develop.ut.expect("a'B").to_equal(1);
  end;
  procedure integers(a_pls pls_integer, a_natural natural, a_positive positive, a_simple simple_integer, a_binary binary_integer) is
  begin
    ut3_develop.ut.expect(a_pls + a_natural + a_positive + a_simple + a_binary).to_equal(case when a_pls = 1 then 15 else 1 end);
  end;
  procedure no_description(a_amount number, a_half number) is
  begin
    null;
  end;
  procedure more_types(a_double binary_double, a_national nvarchar2, a_ds interval day to second, a_ym interval year to month, a_raw raw, a_clob clob) is
  begin
    ut3_develop.ut.expect(a_double).to_equal(1.5d);
    ut3_develop.ut.expect(a_national = unistr('n\00e4')).to_be_true();
    ut3_develop.ut.expect(a_ds).to_equal(interval '1 02:00:00' day to second);
    ut3_develop.ut.expect(a_ym).to_equal(interval '1-2' year to month);
    ut3_develop.ut.expect(rawtohex(a_raw)).to_equal('0AFF');
    ut3_develop.ut.expect(a_clob).to_equal(to_clob('long text'));
  end;
  procedure no_parameters is
  begin
    null;
  end;
  procedure record_parameter(a_record t_record) is
  begin
    null;
  end;
  procedure package_collection_parameter(a_numbers t_numbers) is
  begin
    null;
  end;
  procedure json_object_parameter(a_object json_object_t) is
  begin
    null;
  end;
  procedure blob_parameter(a_blob blob) is
  begin
    null;
  end;
end;~';

    execute immediate q'~create or replace package tc_sources as
  function get_cases return json_array_t;
end;~';
    execute immediate q'~create or replace package body tc_sources as
  function get_cases return json_array_t is
  begin
    return json_array_t('[[4, 2], {"a_half": 5, "a_amount": 10}]');
  end;
end;~';

    execute immediate q'~create or replace package tc_json_source as
  --%suite(JSON sources)
  --%beforeall(set_up)
  --%afterall(tear_down)

  c_limit constant number := 100;
  procedure set_up;
  procedure tear_down;

  --%test(Before beforeall)
  --%testcasesource(get_set_up_done)
  procedure before_beforeall(a_set_up_done number);
  function get_set_up_done return json_array_t;

  --%test(Half of {a_amount} from table is {a_half})
  --%testcasesource(get_rows)
  procedure from_table(a_amount number, a_half number);
  function get_rows return json_array_t;

  --%test(From another package: half of {a_amount} is {a_half})
  --%testcasesource(tc_sources.get_cases)
  procedure from_other_package(a_amount number, a_half number);

  --%test(From owner and package: half of {a_amount} is {a_half})
  --%testcasesource(ut3_user.tc_sources.get_cases)
  procedure from_owner_and_package(a_amount number, a_half number);

  --%test(From a function with default arguments: half of {a_amount} is {a_half})
  --%testcasesource(get_with_default)
  procedure from_function_with_default(a_amount number, a_half number);
  function get_with_default(a_factor number := 2) return json_array_t;

  --%test(Built with the PL/SQL JSON API)
  --%testcasesource(get_built)
  procedure built(a_day date, a_limit number, a_moment timestamp with time zone);
  function get_built return json_array_t;

  --%test(Empty array)
  --%testcasesource(get_empty)
  procedure empty_array(a_value number);
  function get_empty return json_array_t;

  --%test(Null)
  --%testcasesource(get_null)
  procedure null_result(a_value number);
  function get_null return json_array_t;

  --%test(json_arrayagg over no rows)
  --%testcasesource(get_no_rows)
  procedure no_rows(a_value number);
  function get_no_rows return json_array_t;

  --%test(Object instead of array)
  --%testcasesource(get_object)
  procedure not_an_array(a_value number);
  function get_object return json_array_t;

  --%test(Scalar element)
  --%testcasesource(get_scalar)
  procedure scalar_element(a_value number);
  function get_scalar return json_array_t;

  --%test(Invalid JSON)
  --%testcasesource(get_invalid)
  procedure invalid_json(a_value number);
  function get_invalid return json_array_t;

  --%test(Wrong return type)
  --%testcasesource(get_number)
  procedure wrong_return_type(a_value number);
  function get_number return number;

  --%test(JSON as text)
  --%testcasesource(get_clob)
  procedure json_as_text(a_value number);
  function get_clob return clob;

  --%test(Missing function)
  --%testcasesource(get_nothing)
  procedure missing_function(a_value number);

  --%test(Failing function)
  --%testcasesource(get_failing)
  procedure failing_function(a_value number);
  function get_failing return json_array_t;

  --%test(Disabled)
  --%disabled
  --%testcasesource(get_failing)
  procedure disabled_source(a_value number);

  --%test(Values that don't fit)
  --%testcasesource(get_mismatching)
  procedure mismatching(a_number number, a_text varchar2);
  function get_mismatching return json_array_t;

  --%test(Long values)
  --%testcasesource(get_long)
  procedure long_values(a_text varchar2, a_note clob);
  function get_long return json_array_t;

  --%test
  --%testcasesource(get_one)
  procedure no_description(a_value number);
  function get_one return json_array_t;

  --%test(Overloaded)
  --%testcasesource(get_one)
  procedure overloaded(a_value number);
  procedure overloaded(a_value varchar2, a_other number);

  --%test(No parameters)
  --%testcasesource(get_one)
  procedure no_parameters;

  --%test(Shared source: amount {a_amount})
  --%testcasesource(tc_sources.get_cases)
  procedure shared_source(a_amount number);

  --%test(Changes data)
  --%testcasesource(get_changing_data)
  procedure changing_data(a_value number);
  function get_changing_data return json_array_t;

  --%test(Plain)
  procedure plain;

  --%context(Disabled context)
  --%name(disabled_context)
  --%disabled

    --%test(In a disabled context)
    --%testcasesource(get_empty)
    procedure in_disabled_context(a_value number);

  --%endcontext
end;~';
    execute immediate q'~create or replace package body tc_json_source as
  g_set_up_done number := 0;
  procedure set_up is
  begin
    g_set_up_done := 1;
  end;
  procedure tear_down is
  begin
    g_set_up_done := 0;
  end;
  procedure before_beforeall(a_set_up_done number) is
  begin
    ut3_develop.ut.expect(a_set_up_done).to_equal(0);
    ut3_develop.ut.expect(g_set_up_done).to_equal(1);
  end;
  function get_set_up_done return json_array_t is
  begin
    return json_array_t('[[' || g_set_up_done || ']]');
  end;
  procedure check_half(a_amount number, a_half number) is
  begin
    ut3_develop.ut.expect(a_amount / 2).to_equal(a_half);
  end;
  procedure from_table(a_amount number, a_half number) is
  begin
    check_half(a_amount, a_half);
  end;
  function get_rows return json_array_t is
    l_json clob;
  begin
    select json_arrayagg(json_object('a_amount' value a_amount, 'a_half' value a_half) order by a_amount returning clob)
      into l_json
      from test_case_source_rows;
    return json_array_t(nvl(l_json, '[]'));
  end;
  procedure from_other_package(a_amount number, a_half number) is
  begin
    check_half(a_amount, a_half);
  end;
  procedure from_owner_and_package(a_amount number, a_half number) is
  begin
    check_half(a_amount, a_half);
  end;
  procedure from_function_with_default(a_amount number, a_half number) is
  begin
    check_half(a_amount, a_half);
  end;
  function get_with_default(a_factor number := 2) return json_array_t is
  begin
    return json_array_t('[[' || 3 * a_factor || ', 3]]');
  end;
  procedure built(a_day date, a_limit number, a_moment timestamp with time zone) is
  begin
    ut3_develop.ut.expect(a_day).to_equal(trunc(sysdate));
    ut3_develop.ut.expect(a_limit).to_equal(c_limit);
    ut3_develop.ut.expect(a_moment).to_be_between(systimestamp - interval '1' minute, systimestamp);
  end;
  function get_built return json_array_t is
    l_cases json_array_t := json_array_t();
    l_case  json_object_t := json_object_t();
  begin
    l_case.put('a_day', trunc(sysdate));
    l_case.put('a_limit', c_limit);
    -- Oracle 19c has no put for TIMESTAMP WITH TIME ZONE; localtimestamp is a TIMESTAMP in the session time zone
    l_case.put('a_moment', localtimestamp);
    l_cases.append(l_case);
    return l_cases;
  end;
  procedure empty_array(a_value number) is
  begin
    null;
  end;
  function get_empty return json_array_t is
  begin
    return json_array_t();
  end;
  procedure null_result(a_value number) is
  begin
    null;
  end;
  function get_null return json_array_t is
  begin
    return null;
  end;
  procedure no_rows(a_value number) is
  begin
    null;
  end;
  function get_no_rows return json_array_t is
    l_json clob;
  begin
    select json_arrayagg(json_array(a_amount) returning clob) into l_json from test_case_rows where 1 = 0;
    -- json_arrayagg returns null when there are no rows, and json_array_t can't parse null
    return json_array_t(nvl(l_json, '[]'));
  end;
  procedure not_an_array(a_value number) is
  begin
    null;
  end;
  function get_object return json_array_t is
  begin
    return json_array_t('{"a_value": 1}');
  end;
  procedure scalar_element(a_value number) is
  begin
    null;
  end;
  function get_scalar return json_array_t is
  begin
    return json_array_t('[[1], 2]');
  end;
  procedure invalid_json(a_value number) is
  begin
    null;
  end;
  function get_invalid return json_array_t is
  begin
    return json_array_t('[[1],');
  end;
  procedure wrong_return_type(a_value number) is
  begin
    null;
  end;
  function get_number return number is
  begin
    return 1;
  end;
  procedure json_as_text(a_value number) is
  begin
    null;
  end;
  function get_clob return clob is
  begin
    return '[[1]]';
  end;
  procedure missing_function(a_value number) is
  begin
    null;
  end;
  procedure failing_function(a_value number) is
  begin
    null;
  end;
  function get_failing return json_array_t is
  begin
    raise_application_error(-20999, 'Test case source failed on purpose');
  end;
  procedure disabled_source(a_value number) is
  begin
    null;
  end;
  procedure mismatching(a_number number, a_text varchar2) is
  begin
    ut3_develop.ut.expect(a_number).to_equal(1);
  end;
  function get_mismatching return json_array_t is
  begin
    return json_array_t('[[1, "x"], ["abc", "x"], [1, "x", 3, 4], {"a_x": 1}, {"a_number": 1, "A_NUMBER": 1}, [1, {"a": 1}], {"a_text": "x"}]');
  end;
  procedure long_values(a_text varchar2, a_note clob) is
  begin
    ut3_develop.ut.expect(length(a_text)).to_equal(5000);
    ut3_develop.ut.expect(dbms_lob.getlength(a_note)).to_equal(100000);
  end;
  function get_long return json_array_t is
    l_note clob;
  begin
    for i in 1 .. 10 loop
      l_note := l_note || rpad('x', 10000, 'x');
    end loop;
    -- parsed as JSON text: Oracle 19c has no append for CLOB, and json_element_t.parse rejects a scalar
    return json_array_t('[["' || rpad('y', 5000, 'y') || '", "' || l_note || '"]]');
  end;
  procedure no_description(a_value number) is
  begin
    null;
  end;
  function get_one return json_array_t is
  begin
    return json_array_t('[[1]]');
  end;
  procedure overloaded(a_value number) is
  begin
    null;
  end;
  procedure overloaded(a_value varchar2, a_other number) is
  begin
    null;
  end;
  procedure no_parameters is
  begin
    null;
  end;
  procedure changing_data(a_value number) is
    l_count integer;
  begin
    select count(*) into l_count from test_case_rows where a_amount = 99;
    ut3_develop.ut.expect(l_count).to_equal(0);
  end;
  function get_changing_data return json_array_t is
  begin
    insert into test_case_rows values (99, 99);
    return json_array_t('[[1]]');
  end;
  procedure shared_source(a_amount number) is
  begin
    ut3_develop.ut.expect(a_amount).to_be_between(4, 10);
  end;
  procedure plain is
  begin
    null;
  end;
  procedure in_disabled_context(a_value number) is
  begin
    null;
  end;
end;~';

    execute immediate q'~create or replace package tc_times as
  --%suite(Dates and times)

  --%test(JSON {1})
  --%testcase(["2026-03-31T12:00:00-05:00", "2026-03-31T12:00:00.123456", "2026-03-31T12:00:00", "2026-03-31T12:00:00Z"])
  --%testcase({"a_date": "2026-03-31T12:00:00 -05:00", "a_ts": "2026-03-31T12:00:00.123456", "a_tz": "2026-03-31T12:00:00", "a_ltz": "2026-03-31T12:00:00Z"})
  procedure json_strings(a_date date, a_ts timestamp, a_tz timestamp with time zone, a_ltz timestamp with local time zone);

  --%test(Date only {1})
  --%testcase(["2026-03-15", "2026-03-15"])
  procedure date_only(a_date date, a_ts timestamp);

  --%test(Other format {1})
  --%testcase(["31.03.2026"])
  procedure other_format(a_date date);
end;~';
    execute immediate q'~create or replace package body tc_times as
  procedure check_values(a_date date, a_ts timestamp, a_tz timestamp with time zone, a_ltz timestamp with local time zone) is
  begin
    -- a time zone is dropped when the value is assigned to a DATE or TIMESTAMP, as in any PL/SQL assignment
    ut3_develop.ut.expect(to_char(a_date, 'yyyy-mm-dd hh24:mi:ss')).to_equal('2026-03-31 12:00:00');
    ut3_develop.ut.expect(to_char(a_ts, 'yyyy-mm-dd hh24:mi:ss.ff6')).to_equal('2026-03-31 12:00:00.123456');
    -- a value without time zone gets the session time zone; its offset on that date, not today (daylight saving time)
    ut3_develop.ut.expect(to_char(a_tz, 'yyyy-mm-dd hh24:mi:ss tzh:tzm')).to_equal(
      to_char(from_tz(timestamp '2026-03-31 12:00:00', sessiontimezone), 'yyyy-mm-dd hh24:mi:ss tzh:tzm')
    );
    ut3_develop.ut.expect(to_char(a_ltz, 'yyyy-mm-dd hh24:mi:ss')).to_equal(
      to_char(from_tz(timestamp '2026-03-31 12:00:00', '+00:00') at time zone sessiontimezone, 'yyyy-mm-dd hh24:mi:ss')
    );
  end;
  procedure json_strings(a_date date, a_ts timestamp, a_tz timestamp with time zone, a_ltz timestamp with local time zone) is
  begin
    check_values(a_date, a_ts, a_tz, a_ltz);
  end;
  procedure date_only(a_date date, a_ts timestamp) is
  begin
    ut3_develop.ut.expect(to_char(a_date, 'yyyy-mm-dd hh24:mi:ss')).to_equal('2026-03-15 00:00:00');
    ut3_develop.ut.expect(to_char(a_ts, 'yyyy-mm-dd hh24:mi:ss.ff3')).to_equal('2026-03-15 00:00:00.000');
  end;
  procedure other_format(a_date date) is
  begin
    null;
  end;
end;~';

    execute immediate q'~create or replace package tc_options as
  --%suite(Options of the test procedure)
  --%beforeeach(log_before_each)
  --%aftereach(log_after_each)

  g_log varchar2(4000);
  procedure log_before_each;
  procedure log_after_each;
  procedure log_before_test;
  procedure log_after_test;

  --%test(Inline {1})
  --%beforetest(log_before_test)
  --%aftertest(log_after_test)
  --%tags(inline_tag)
  --%testcase([1])
  --%testcase([2])
  procedure inline(a_value number);

  --%test(Source {1})
  --%beforetest(log_before_test)
  --%aftertest(log_after_test)
  --%tags(source_tag)
  --%testcasesource(get_cases)
  procedure from_source(a_value number);
  function get_cases return json_array_t;

  --%test(Manual rollback {1})
  --%rollback(manual)
  --%testcase(["insert"])
  --%testcase(["check"])
  procedure manual_rollback(a_action varchar2);
end;~';
    execute immediate q'~create or replace package body tc_options as
  procedure log_before_each is
  begin
    g_log := g_log || 'before each;';
  end;
  procedure log_after_each is
  begin
    g_log := g_log || 'after each;';
  end;
  procedure log_before_test is
  begin
    g_log := g_log || 'before test;';
  end;
  procedure log_after_test is
  begin
    g_log := g_log || 'after test;';
  end;
  procedure inline(a_value number) is
  begin
    g_log := g_log || 'inline ' || a_value || ';';
  end;
  procedure from_source(a_value number) is
  begin
    g_log := g_log || 'source ' || a_value || ';';
  end;
  function get_cases return json_array_t is
  begin
    return json_array_t('[[1], [2]]');
  end;
  procedure manual_rollback(a_action varchar2) is
    l_count integer;
  begin
    if a_action = 'insert' then
      insert into test_case_rows values (77, 77);
    else
      select count(*) into l_count from test_case_rows where a_amount = 77;
      delete from test_case_rows where a_amount = 77;
      ut3_develop.ut.expect(l_count, 'the row of the first test case').to_equal(1);
    end if;
  end;
end;~';
  end;

  procedure drop_test_case_suites is
    pragma autonomous_transaction;
  begin
    for r in (
      select object_name, object_type
        from user_objects
       where object_name in (
               'TC_DISCOUNT_JSON', 'TC_DISCOUNT_SOURCE', 'TC_INLINE', 'TC_SOURCES', 'TC_JSON_SOURCE', 'TC_TIMES', 'TC_OPTIONS', 'GET_DISCOUNT'
             )
         and object_type in ('PACKAGE', 'FUNCTION')
    ) loop
      execute immediate 'drop ' || r.object_type || ' ' || r.object_name;
    end loop;
    execute immediate 'drop table test_case_rows purge';
    execute immediate 'drop table test_case_source_rows purge';
    execute immediate 'drop type test_case_numbers';
    execute immediate 'drop type test_case_pair';
  end;

  -- other NLS settings and session time zone than usual, to show that test cases don't depend on them
  procedure set_other_session is
  begin
    g_time_zone := sessiontimezone;
    select ut3_develop.ut_key_value_pair(parameter, value)
      bulk collect into g_nls_parameters
      from nls_session_parameters
     where parameter in ('NLS_DATE_FORMAT', 'NLS_TIMESTAMP_FORMAT', 'NLS_TIMESTAMP_TZ_FORMAT', 'NLS_NUMERIC_CHARACTERS');
    execute immediate q'[alter session set time_zone = '+02:00']';
    execute immediate q'[alter session set nls_date_format = 'DD.MM.YYYY']';
    execute immediate q'[alter session set nls_timestamp_format = 'DD.MM.YYYY HH24:MI:SSXFF']';
    execute immediate q'[alter session set nls_timestamp_tz_format = 'DD.MM.YYYY HH24:MI:SSXFF TZR']';
    execute immediate q'[alter session set nls_numeric_characters = ',.']';
  end;

  procedure restore_session is
  begin
    execute immediate 'alter session set time_zone = ''' || g_time_zone || '''';
    for i in 1 .. g_nls_parameters.count loop
      execute immediate 'alter session set ' || g_nls_parameters(i).key || ' = ''' || g_nls_parameters(i).value || '''';
    end loop;
  end;

  function run_report(a_path varchar2) return clob is
    l_results ut3_develop.ut_varchar2_list;
  begin
    select * bulk collect into l_results from table(ut3_develop.ut.run(a_path));
    return ut3_tester_helper.main_helper.table_to_clob(l_results);
  end;

  function run_report(a_paths ut3_develop.ut_varchar2_list) return clob is
    l_results ut3_develop.ut_varchar2_list;
  begin
    select * bulk collect into l_results from table(ut3_develop.ut.run(a_paths));
    return ut3_tester_helper.main_helper.table_to_clob(l_results);
  end;

  procedure create_tc_changing(a_parameter_type varchar2, a_json varchar2) is
    pragma autonomous_transaction;
  begin
    execute immediate 'create or replace package tc_changing as
  --%suite

  --%test
  --%testcase(' || a_json || ')
  procedure t(a_value ' || a_parameter_type || ');
end;';
    execute immediate 'create or replace package body tc_changing as
  procedure t(a_value ' || a_parameter_type || ') is
  begin
    null;
  end;
end;';
  end;

  procedure parameters_changed_between_runs is
  begin
    create_tc_changing('number', '[1]');
    ut.expect(run_report('tc_changing')).to_be_like('%1 tests, 0 failed, 0 errored%');
    -- "x" can't be converted to the number of the first version
    create_tc_changing('varchar2', '["x"]');
    ut.expect(run_report('tc_changing')).to_be_like('%1 tests, 0 failed, 0 errored%');
  end;

  procedure drop_tc_changing is
    pragma autonomous_transaction;
  begin
    execute immediate 'drop package tc_changing';
  end;

  -- the lines of the report that start with a_prefix, without execution times
  function report_lines(a_path varchar2, a_prefix varchar2, a_random_seed positive := null) return varchar2 is
    l_results ut3_develop.ut_varchar2_list;
    l_result  varchar2(32767);
  begin
    select * bulk collect into l_results from table(ut3_develop.ut.run(a_path, a_random_test_order_seed => a_random_seed));
    for i in 1 .. l_results.count loop
      if ltrim(l_results(i)) like a_prefix || '%' then
        l_result := l_result || case when l_result is not null then chr(10) end
          || regexp_replace(trim(l_results(i)), ' \[[^]]*\]( \(FAILED - [0-9]+\))?$', '\1');
      end if;
    end loop;
    return l_result;
  end;

  procedure discount_json_arguments is
  begin
    ut.expect(report_lines('tc_discount_json', 'Discount for')).to_equal(c_discount_cases);
    ut.expect(run_report('tc_discount_json')).to_be_like('%4 tests, 0 failed, 0 errored, 0 disabled, 0 warning(s)%');
  end;

  procedure discount_json_source is
  begin
    ut.expect(report_lines('tc_discount_source', 'Discount for')).to_equal(c_discount_cases);
    ut.expect(run_report('tc_discount_source')).to_be_like('%4 tests, 0 failed, 0 errored, 0 disabled, 0 warning(s)%');
  end;

  procedure discount_independent_of_nls is
    l_lines varchar2(32767);
  begin
    set_other_session();
    for r in (
      select column_value suite
        from table(ut3_develop.ut_varchar2_list(
               'tc_discount_json', 'tc_discount_source'
             ))
    ) loop
      l_lines := report_lines(r.suite, 'Discount for');
      ut.expect(l_lines, r.suite).to_equal(c_discount_cases);
    end loop;
    restore_session();
  exception
    when others then
      restore_session();
      raise;
  end;

  procedure testcase_runs_each_case is
  begin
    ut.expect(report_lines('tc_inline.half', 'Half of')).to_equal(
      'Half of 2000 is 1000' || chr(10) ||
      'Half of 10 is 5' || chr(10) ||
      'Half of 3 is 2 (FAILED - 1)' || chr(10) ||
      'Half of 8 is 4' || chr(10) ||
      'Half of 1 is 1 (FAILED - 2)'
    );
  end;

  procedure testcase_by_path is
  begin
    ut.expect(run_report('tc_inline.half')).to_be_like('%5 tests, 2 failed, 0 errored%');
  end;

  procedure testcase_single_case_by_path is
  begin
    ut.expect(run_report('tc_inline.half[5]')).to_be_like('%Half of 1 is 1 [%1 tests, 1 failed, 0 errored%');
    ut.expect(run_report(':tc_inline.half[2]')).to_be_like('%Half of 10 is 5 [%1 tests, 0 failed, 0 errored%');
    ut.expect(run_report('tc_inline.half[4]')).to_be_like('%Half of 8 is 4 [%1 tests, 0 failed, 0 errored%');
  end;

  procedure testcase_number_on_package is
    l_results ut3_develop.ut_varchar2_list;
  begin
    select * bulk collect into l_results from table(ut3_develop.ut.run('tc_inline[2]'));
  end;

  procedure testcase_reported_names is
    l_results ut3_develop.ut_varchar2_list;
  begin
    ut.expect(run_report('tc_inline.half')).to_be_like('%Failures:%1) half[3]%2) half[5]%');

    select * bulk collect into l_results
      from table(ut3_develop.ut.run('tc_inline.half', ut3_develop.ut_junit_reporter()));
    ut.expect(ut3_tester_helper.main_helper.table_to_clob(l_results)).to_be_like(
      '%<testcase classname="tc_inline"%name="Half of 2000 is 1000"%' ||
      '%<testcase classname="tc_inline"%name="Half of 1 is 1"%'
    );

    select * bulk collect into l_results
      from table(ut3_develop.ut.run('tc_inline.half', ut3_develop.ut_teamcity_reporter()));
    ut.expect(ut3_tester_helper.main_helper.table_to_clob(l_results)).to_be_like(
      '%testStarted%name=''ut3_user.tc_inline.half|[1|]''%' ||
      '%testStarted%name=''ut3_user.tc_inline.half|[5|]''%'
    );
  end;

  procedure testcase_strings is
  begin
    ut.expect(report_lines('tc_inline.strings', 'Text')).to_equal(
      'Text it''s "quoted"' || chr(10) ||
      'Text it''s "quoted"' || chr(10) ||
      'Text ' || unistr('\00e4\00f6\00fc\20ac') || chr(10) ||
      'Text ' || unistr('\00e4\00f6\00fc\20ac')
    );
    ut.expect(run_report('tc_inline.strings')).to_be_like('%4 tests, 0 failed, 0 errored%');
  end;

  procedure testcase_defaults is
  begin
    ut.expect(run_report('tc_inline.defaults')).to_be_like('%Default for 1 [%Default for 2 [%Default for 3 [%3 tests, 0 failed, 0 errored%');
  end;

  procedure testcase_json_conversions is
  begin
    ut.expect(run_report('tc_inline.conversions')).to_be_like('%1 tests, 0 failed, 0 errored%');
  end;

  procedure testcase_json_booleans is
  begin
    ut.expect(run_report('tc_inline.booleans')).to_be_like(
      '%Flag true is yes [%Flag false is no [%Flag null is null [%Flag yes is error [%' ||
      'booleans[4]%ORA-20220: Invalid JSON test case: the value "yes" can''t be passed to parameter A_FLAG of type BOOLEAN.%' ||
      'ORA-20220: true or false is expected.%' ||
      '4 tests, 0 failed, 1 errored%'
    );
  end;

  procedure testcase_json_objects is
  begin
    ut.expect(run_report('tc_inline.objects')).to_be_like(
      '%objects[4]%ORA-20220: Invalid JSON test case: the value {"amount":8} can''t be passed to parameter A_PAIR of type TEST_CASE_PAIR.%ORA-40601%' ||
      'objects[5]%ORA-20220: Invalid JSON test case: the value {"amount":8,"halfx":4} can''t be passed to parameter A_PAIR%ORA-40601%' ||
      'objects[6]%ORA-20220: Invalid JSON test case: the value 5 can''t be passed to parameter A_NUMBERS of type TEST_CASE_NUMBERS.%' ||
      'ORA-20220: A JSON array is expected.%6 tests, 0 failed, 3 errored%'
    );
  end;

  procedure testcase_json_unsupported_type is
  begin
    ut.expect(run_report('tc_inline.unsupported')).to_be_like(
      '%Invalid JSON test case: parameter A_XML has a data type that can''t be passed from JSON: XMLTYPE.%1 tests, 0 failed, 1 errored%'
    );
  end;

  procedure testcase_json_overloaded is
  begin
    ut.expect(run_report('tc_inline.overloaded')).to_be_like(
      '%Invalid JSON test case: JSON test cases can''t be used with the overloaded procedure OVERLOADED.%1 tests, 0 failed, 1 errored%'
    );
  end;

  procedure testcase_not_json is
  begin
    ut.expect(run_report('tc_inline.not_json')).to_be_like(
      '%Not JSON (1, 2) [%Not JSON (1, 2) [%Not JSON ([1, 2) [%' ||
      'not_json[1]%Invalid JSON test case: a JSON array or object is expected.%' ||
      'not_json[3]%Invalid JSON test case: it is not valid JSON.%' ||
      '3 tests, 0 failed, 2 errored, 0 disabled, 0 warning(s)%'
    );
  end;

  procedure testcase_arguments_dont_fit is
  begin
    ut.expect(run_report('tc_inline.arguments_dont_fit')).to_be_like(
      '%arguments_dont_fit[2]%Invalid JSON test case: the value 1 can''t be passed to parameter A_PAIR of type TEST_CASE_PAIR.%' ||
      'ORA-20220: A JSON object is expected.%' ||
      'arguments_dont_fit[3]%parameter A_PAIR of type TEST_CASE_PAIR.%ORA-40603%3 tests, 0 failed, 2 errored%'
    );
  end;

  procedure testcase_extra_values is
  begin
    ut.expect(report_lines('tc_inline.extras', 'Half of')).to_equal(
      'Half of 8 is 4' || chr(10) ||
      'Half of 6 is 3'
    );
    ut.expect(run_report('tc_inline.extras')).to_be_like('%2 tests, 0 failed, 0 errored, 0 disabled, 0 warning(s)%');
  end;

  procedure testcase_duplicates is
  begin
    ut.expect(run_report('tc_inline.duplicates')).to_be_like('%Duplicate 1 [%Duplicate 1 [%2 tests, 0 failed, 0 errored%');
  end;

  procedure testcase_unknown_placeholder is
  begin
    ut.expect(report_lines('tc_inline.unknown_placeholder', 'Not existing')).to_equal('Not existing {reference} (4, 2)');
  end;

  procedure testcase_injection is
    l_count integer;
  begin
    -- the table is created by the beforeall, so it is accessed with dynamic SQL
    execute immediate 'insert into test_case_rows values (1, 1)';
    ut.expect(run_report('tc_inline.injection')).to_be_like('%3 tests, 0 failed, 0 errored%');
    ut.expect(run_report('tc_inline.quoted_parameter')).to_be_like('%2 tests, 0 failed, 0 errored%');
    execute immediate 'select count(*) from test_case_rows' into l_count;
    ut.expect(l_count).to_equal(1);
  end;

  procedure source_json_before_beforeall is
  begin
    ut.expect(run_report('tc_json_source.before_beforeall')).to_be_like('%1 tests, 0 failed, 0 errored%');
    ut.expect(run_report('tc_json_source.from_table')).to_be_like(
      '%Half of 3 from table is 2 [% (FAILED - 1)%Half of 4 from table is 2 [%Half of 10 from table is 5 [%' ||
      '%1) from_table[1]%3 tests, 1 failed, 0 errored%'
    );
  end;

  procedure source_json_function_reference is
  begin
    ut.expect(run_report('tc_json_source.from_other_package')).to_be_like(
      '%From another package: half of 4 is 2 [%From another package: half of 10 is 5 [%2 tests, 0 failed, 0 errored%'
    );
    ut.expect(run_report('tc_json_source.from_owner_and_package')).to_be_like('%2 tests, 0 failed, 0 errored%');
    ut.expect(run_report('tc_json_source.from_function_with_default')).to_be_like(
      '%From a function with default arguments: half of 6 is 3 [%1 tests, 0 failed, 0 errored%'
    );
  end;

  procedure source_json_built is
  begin
    ut.expect(run_report('tc_json_source.built')).to_be_like('%1 tests, 0 failed, 0 errored%');
  end;

  procedure source_json_no_test_cases is
  begin
    for r in (select column_value test_name from table(ut3_develop.ut_varchar2_list('empty_array', 'null_result', 'no_rows'))) loop
      ut.expect(run_report('tc_json_source.' || r.test_name), r.test_name).to_be_like(
        '%The --%testcasesource function returned no test cases.%0 tests, 0 failed, 0 errored, 0 disabled, 1 warning(s)%'
      );
    end loop;
  end;

  procedure source_json_invalid_result is
  begin
    ut.expect(run_report('tc_json_source.not_an_array')).to_be_like(
      '%The --%testcasesource function failed.%ORA-40587%1 tests, 0 failed, 1 errored%'
    );
    ut.expect(run_report('tc_json_source.scalar_element')).to_be_like(
      '%Scalar element (1) [%Scalar element (2) [%' ||
      'scalar_element[2]%Invalid JSON test case: a JSON array or object is expected.%2 tests, 0 failed, 1 errored%'
    );
    ut.expect(run_report('tc_json_source.invalid_json')).to_be_like(
      '%The --%testcasesource function failed.%ORA-40441%1 tests, 0 failed, 1 errored%'
    );
  end;

  procedure source_function_errors is
  begin
    ut.expect(run_report('tc_json_source.wrong_return_type')).to_be_like(
      '%The --%testcasesource function get_number must return json_array_t, not NUMBER.%1 tests, 0 failed, 1 errored%'
    );
    ut.expect(run_report('tc_json_source.json_as_text')).to_be_like(
      '%The --%testcasesource function get_clob must return json_array_t, not CLOB.%1 tests, 0 failed, 1 errored%'
    );
    ut.expect(run_report('tc_json_source.missing_function')).to_be_like(
      '%The --%testcasesource function get_nothing doesn''t exist or can''t be called without arguments.%1 tests, 0 failed, 1 errored%'
    );
    ut.expect(run_report('tc_json_source.failing_function')).to_be_like(
      '%The --%testcasesource function failed.%ORA-20999: Test case source failed on purpose%1 tests, 0 failed, 1 errored%'
    );
  end;

  procedure source_disabled is
  begin
    ut.expect(run_report('tc_json_source.disabled_source')).to_be_like('%1 tests, 0 failed, 0 errored, 1 disabled%');
    -- get_empty returns no test cases: the test would be removed with a warning if its function were called
    ut.expect(run_report('tc_json_source.in_disabled_context')).to_be_like(
      '%1 tests, 0 failed, 0 errored, 1 disabled, 0 warning(s)%'
    );
  end;

  procedure testcase_conversion_throws is
  begin
    ut.expect(run_report('tc_inline.conversion_throws')).to_be_like(
      '%conversion_throws[1]%ORA-01722%2 tests, 0 failed, 1 errored%'
    );
  end;

  procedure source_case_number_by_wildcard is
  begin
    -- from_table has 3 test cases, the other from_* tests fewer
    ut.expect(run_report('tc_json_source.from_*[3]')).to_be_like('%Half of 10 from table is 5 [%1 tests, 0 failed, 0 errored%');
  end;

  procedure source_case_number_by_wildcard_too_high is
    c_suite_package_not_found constant integer := -20204; -- ut_utils.gc_suite_package_not_found
    l_results ut3_develop.ut_varchar2_list;
    l_paths   ut3_develop.ut_varchar2_list := ut3_develop.ut_varchar2_list(
      'tc_json_source.from_*[9]', 'tc_json_source.from_table, tc_json_source.from_*[9]'
    );
  begin
    for i in 1 .. l_paths.count loop
      begin
        select * bulk collect into l_results from table(ut3_develop.ut.run(l_paths(i)));
        ut.fail('No error for ' || l_paths(i));
      exception
        when others then
          ut.expect(sqlcode, l_paths(i)).to_equal(c_suite_package_not_found);
          ut.expect(sqlerrm, l_paths(i)).to_be_like('%UT3_USER.tc_json_source.from\_*[9] does not exist%', '\');
      end;
    end loop;
  end;

  procedure source_case_number_by_wildcard_not_called is
  begin
    -- the test errors, as its function fails
    ut.expect(run_report('tc_json_source.failing_*[9]')).to_be_like('%1 tests, 0 failed, 1 errored, 0 disabled%');
    ut.expect(run_report('tc_json_source.disabled_*[9]')).to_be_like('%1 tests, 0 failed, 0 errored, 1 disabled%');
  end;

  procedure case_number_format is
    c_invalid_path_format constant integer := -20202; -- ut_utils.gc_invalid_path_format
    l_results ut3_develop.ut_varchar2_list;
    l_paths   ut3_develop.ut_varchar2_list := ut3_develop.ut_varchar2_list(
      'tc_json_source.from_table[0]', 'tc_json_source.from_table[02]', 'tc_inline.half[0]', ':tc_inline.half[01]'
    );
  begin
    for i in 1 .. l_paths.count loop
      begin
        select * bulk collect into l_results from table(ut3_develop.ut.run(l_paths(i)));
        ut.fail('No error for path ' || l_paths(i));
      exception
        when others then
          ut.expect(sqlcode, l_paths(i)).to_equal(c_invalid_path_format);
      end;
    end loop;
  end;

  procedure source_random_order is
    l_natural varchar2(32767) := report_lines('tc_json_source.from_table', 'Half of');
    l_ordered varchar2(32767);
    l_differs boolean := false;
  begin
    for l_seed in 1 .. 5 loop
      l_ordered := report_lines('tc_json_source.from_table', 'Half of', l_seed);
      ut.expect(report_lines('tc_json_source.from_table', 'Half of', l_seed), 'the same order with the same seed').to_equal(l_ordered);
      ut.expect(length(l_ordered), 'all test cases').to_equal(length(l_natural));
      l_differs := l_differs or l_ordered != l_natural;
    end loop;
    ut.expect(l_differs, 'another order than without seed').to_be_true();
  end;

  procedure testcase_no_description is
  begin
    ut.expect(run_report('tc_inline.no_description')).to_be_like('%no_description[1] (4, 2) [%1 tests, 0 failed, 0 errored%');
  end;

  procedure testcase_json_more_types is
  begin
    ut.expect(run_report('tc_inline.more_types')).to_be_like('%1 tests, 0 failed, 0 errored%');
    ut.expect(run_report('tc_inline.integers')).to_be_like('%Integers 1 [%Integers -1 [%2 tests, 0 failed, 0 errored%');
  end;

  procedure testcase_without_parameters is
  begin
    ut.expect(run_report('tc_inline.no_parameters')).to_be_like(
      '%no_parameters[1]%Invalid JSON test case: the procedure NO_PARAMETERS has no parameters, so it can''t be run with test cases.%' ||
      'no_parameters[2]%Invalid JSON test case: the procedure NO_PARAMETERS has no parameters%2 tests, 0 failed, 2 errored%'
    );
  end;

  procedure testcase_json_record_parameter is
  begin
    ut.expect(run_report('tc_inline.record_parameter')).to_be_like(
      '%Invalid JSON test case: parameter A_RECORD has a data type that can''t be passed from JSON: TC_INLINE.T_RECORD.%1 tests, 0 failed, 1 errored%'
    );
  end;

  procedure testcase_json_package_types is
  begin
    ut.expect(run_report('tc_inline.package_collection_parameter')).to_be_like(
      '%parameter A_NUMBERS has a data type that can''t be passed from JSON: TC_INLINE.T_NUMBERS.%1 tests, 0 failed, 1 errored%'
    );
    ut.expect(run_report('tc_inline.json_object_parameter')).to_be_like(
      '%parameter A_OBJECT has a data type that can''t be passed from JSON: JSON_OBJECT_T.%1 tests, 0 failed, 1 errored%'
    );
    ut.expect(run_report('tc_inline.blob_parameter')).to_be_like(
      '%parameter A_BLOB has a data type that can''t be passed from JSON: BLOB.%1 tests, 0 failed, 1 errored%'
    );
  end;

  procedure source_json_overloaded is
  begin
    ut.expect(run_report('tc_json_source.overloaded')).to_be_like(
      '%Invalid JSON test case: JSON test cases can''t be used with the overloaded procedure OVERLOADED.%1 tests, 0 failed, 1 errored%'
    );
  end;

  procedure source_json_values_dont_fit is
  begin
    ut.expect(run_report('tc_json_source.mismatching')).to_be_like(
      '%mismatching[2]%ORA-20220: Invalid JSON test case: the value "abc" can''t be passed to parameter A_NUMBER of type NUMBER.%ORA-01722%' ||
      'mismatching[4]%Invalid JSON test case: no value for parameter A_NUMBER, which has no default value.%' ||
      'mismatching[5]%Invalid JSON test case: parameter A_NUMBER is given twice.%' ||
      'mismatching[6]%' ||
      'mismatching[7]%Invalid JSON test case: no value for parameter A_NUMBER, which has no default value.%' ||
      '7 tests, 0 failed, 5 errored%'
    );
  end;

  procedure source_without_parameters is
  begin
    ut.expect(run_report('tc_json_source.no_parameters')).to_be_like(
      '%no_parameters[1]%Invalid JSON test case: the procedure NO_PARAMETERS has no parameters, so it can''t be run with test cases.%' ||
      '1 tests, 0 failed, 1 errored%'
    );
  end;

  procedure source_changes_rolled_back is
    l_count integer;
  begin
    ut.expect(run_report('tc_json_source.changing_data')).to_be_like('%1 tests, 0 failed, 0 errored%');
    -- the table is created by the beforeall, so it is accessed with dynamic SQL
    execute immediate 'select count(*) from test_case_rows where a_amount = 99' into l_count;
    ut.expect(l_count).to_equal(0);
  end;

  procedure source_shared is
  begin
    ut.expect(run_report('tc_json_source.shared_source')).to_be_like(
      '%Shared source: amount 4 [%Shared source: amount 10 [%2 tests, 0 failed, 0 errored%'
    );
  end;

  procedure source_single_case_by_path is
  begin
    ut.expect(run_report('tc_json_source.from_table[2]')).to_be_like(
      '%Half of 4 from table is 2 [%1 tests, 0 failed, 0 errored, 0 disabled, 0 warning(s)%'
    );
    ut.expect(run_report(':tc_json_source.from_table[3]')).to_be_like('%Half of 10 from table is 5 [%1 tests, 0 failed, 0 errored%');
    ut.expect(
      run_report(ut3_develop.ut_varchar2_list('tc_json_source.from_table[1]', 'tc_json_source.from_table[3]'))
    ).to_be_like('%Half of 3 from table is 2 [%Half of 10 from table is 5 [%2 tests, 1 failed, 0 errored%');
    ut.expect(
      run_report(ut3_develop.ut_varchar2_list('tc_json_source.from_table[1]', 'tc_json_source.from_table'))
    ).to_be_like('%3 tests, 1 failed, 0 errored%');
    ut.expect(
      run_report(ut3_develop.ut_varchar2_list('tc_json_source.from_table[1]', 'tc_json_source'))
    ).to_be_like('%Half of 3 from table is 2 [%Half of 4 from table is 2 [%Half of 10 from table is 5 [%');
    -- with wildcards
    ut.expect(run_report('tc_json_source.from_tab*[2]')).to_be_like('%Half of 4 from table is 2 [%1 tests, 0 failed, 0 errored%');
    ut.expect(run_report(':tc_json_sour*.from_table[2]')).to_be_like('%Half of 4 from table is 2 [%1 tests, 0 failed, 0 errored%');
  end;

  procedure source_case_number_too_high is
    l_results ut3_develop.ut_varchar2_list;
  begin
    select * bulk collect into l_results from table(ut3_develop.ut.run('tc_json_source.from_table[9]'));
  end;

  procedure source_case_number_on_plain_test is
    l_results ut3_develop.ut_varchar2_list;
  begin
    select * bulk collect into l_results from table(ut3_develop.ut.run('tc_json_source.plain[1]'));
  end;

  procedure source_json_long_values is
  begin
    ut.expect(run_report('tc_json_source.long_values')).to_be_like('%1 tests, 0 failed, 0 errored%');
  end;

  procedure source_no_description is
  begin
    ut.expect(run_report('tc_json_source.no_description')).to_be_like('%no_description[1] (1) [%1 tests, 0 failed, 0 errored%');
  end;

  function get_options_log return varchar2 is
    l_log varchar2(4000);
  begin
    -- the package is created by the beforeall, so it is accessed with dynamic SQL
    execute immediate 'begin :l_log := tc_options.g_log; tc_options.g_log := null; end;' using out l_log;
    return l_log;
  end;

  procedure options_hooks is
  begin
    ut.expect(run_report('tc_options.inline')).to_be_like('%2 tests, 0 failed, 0 errored%');
    ut.expect(get_options_log()).to_equal(
      'before each;before test;inline 1;after test;after each;before each;before test;inline 2;after test;after each;'
    );
    ut.expect(run_report('tc_options.from_source')).to_be_like('%2 tests, 0 failed, 0 errored%');
    ut.expect(get_options_log()).to_equal(
      'before each;before test;source 1;after test;after each;before each;before test;source 2;after test;after each;'
    );
  end;

  procedure options_manual_rollback is
  begin
    ut.expect(run_report('tc_options.manual_rollback')).to_be_like('%2 tests, 0 failed, 0 errored%');
  end;

  procedure options_tags is
    l_results ut3_develop.ut_varchar2_list;
  begin
    select * bulk collect into l_results from table(ut3_develop.ut.run('tc_options', a_tags => 'inline_tag'));
    ut.expect(ut3_tester_helper.main_helper.table_to_clob(l_results)).to_be_like('%Inline 1 [%Inline 2 [%2 tests, 0 failed, 0 errored%');
    select * bulk collect into l_results from table(ut3_develop.ut.run('tc_options', a_tags => 'source_tag'));
    ut.expect(ut3_tester_helper.main_helper.table_to_clob(l_results)).to_be_like('%Source 1 [%Source 2 [%2 tests, 0 failed, 0 errored%');
    select * bulk collect into l_results from table(ut3_develop.ut.run('tc_options', a_tags => '!inline_tag&!source_tag'));
    ut.expect(ut3_tester_helper.main_helper.table_to_clob(l_results)).to_be_like('%Manual rollback%2 tests, 0 failed, 0 errored%');
    ut.expect(get_options_log()).to_be_not_null();
  end;

  procedure options_realtime_reporter is
    l_results ut3_develop.ut_varchar2_list;
  begin
    select * bulk collect into l_results from table(ut3_develop.ut.run('tc_options.from_source', ut3_develop.ut_realtime_reporter()));
    -- the test cases are listed before the run starts
    ut.expect(ut3_tester_helper.main_helper.table_to_clob(l_results)).to_be_like(
      '%pre-run%<test id="tc_options.from_source[1]">%<test id="tc_options.from_source[2]">%pre-suite%'
    );
    ut.expect(get_options_log()).to_be_not_null();
  end;

  procedure runner_get_suites_info is
    l_expected sys_refcursor;
    l_actual   sys_refcursor;
  begin
    open l_expected for
      select 'HALF[1]' item_name, 'Half of 2000 is 1000' item_description, 'UT_TEST' item_type, 'tc_inline.half[1]' path from dual union all
      select 'HALF[2]', 'Half of 10 is 5', 'UT_TEST', 'tc_inline.half[2]' from dual union all
      select 'HALF[3]', 'Half of 3 is 2', 'UT_TEST', 'tc_inline.half[3]' from dual union all
      select 'HALF[4]', 'Half of 8 is 4', 'UT_TEST', 'tc_inline.half[4]' from dual union all
      select 'HALF[5]', 'Half of 1 is 1', 'UT_TEST', 'tc_inline.half[5]' from dual union all
      select 'FROM_TABLE[1]', 'Half of 3 from table is 2', 'UT_TEST', 'tc_json_source.from_table[1]' from dual union all
      select 'FROM_TABLE[2]', 'Half of 4 from table is 2', 'UT_TEST', 'tc_json_source.from_table[2]' from dual union all
      select 'FROM_TABLE[3]', 'Half of 10 from table is 5', 'UT_TEST', 'tc_json_source.from_table[3]' from dual union all
      -- a function that fails: the test that errors when it runs
      select 'FAILING_FUNCTION', 'Failing function', 'UT_TEST', 'tc_json_source.failing_function' from dual union all
      -- a function that changes data fails inside the query of get_suites_info
      select 'CHANGING_DATA', 'Changes data', 'UT_TEST', 'tc_json_source.changing_data' from dual union all
      -- a disabled test doesn't call its function
      select 'DISABLED_SOURCE', 'Disabled', 'UT_TEST', 'tc_json_source.disabled_source' from dual union all
      -- nor does a test in a disabled context
      select 'IN_DISABLED_CONTEXT', 'In a disabled context', 'UT_TEST', 'tc_json_source.disabled_context.in_disabled_context' from dual;
    open l_actual for
      select item_name, item_description, item_type, path
        from table(ut3_develop.ut_runner.get_suites_info('UT3_USER', 'TC_INLINE'))
       where item_name like 'HALF%'
       union all
      select item_name, item_description, item_type, path
        from table(ut3_develop.ut_runner.get_suites_info('UT3_USER', 'TC_JSON_SOURCE'))
       where regexp_like(item_name, '^(FROM_TABLE|FAILING_FUNCTION|CHANGING_DATA|DISABLED_SOURCE|EMPTY_ARRAY|IN_DISABLED_CONTEXT)(\[|$)');
    ut.expect(l_actual).to_equal(l_expected).unordered();

    open l_expected for
      select 'FROM_TABLE[2]' item_name, 'Half of 4 from table is 2' item_description from dual;
    open l_actual for
      select item_name, item_description
        from table(ut3_develop.ut_runner.get_suites_info('ut3_user.tc_json_source.from_table[2]'))
       where item_type = 'UT_TEST';
    ut.expect(l_actual).to_equal(l_expected);

    -- like for a path of a test that doesn't exist, nothing is listed for a test case number beyond the test cases
    open l_actual for
      select item_name
        from table(ut3_develop.ut_runner.get_suites_info('ut3_user.tc_json_source.from_table[9]'))
       where item_type = 'UT_TEST';
    ut.expect(l_actual).to_be_empty();
  end;

  procedure runner_is_test is
  begin
    ut.expect(ut3_develop.ut_runner.is_test('UT3_USER', 'TC_INLINE', 'HALF')).to_be_true();
    ut.expect(ut3_develop.ut_runner.is_test('ut3_user', 'tc_json_source', 'from_table')).to_be_true();
    ut.expect(ut3_develop.ut_runner.is_test('UT3_USER', 'TC_INLINE', 'HAL')).to_be_false();
  end;

  procedure times_json is
  begin
    set_other_session();
    ut.expect(run_report('tc_times.json_strings')).to_be_like('%2 tests, 0 failed, 0 errored%');
    restore_session();
  exception
    when others then
      restore_session();
      raise;
  end;

  procedure times_date_only is
  begin
    set_other_session();
    ut.expect(run_report('tc_times.date_only')).to_be_like('%1 tests, 0 failed, 0 errored%');
    restore_session();
  exception
    when others then
      restore_session();
      raise;
  end;

  procedure times_invalid_format is
  begin
    ut.expect(run_report('tc_times.other_format')).to_be_like(
      '%other_format[1]%ORA-20220: Invalid JSON test case: the value "31.03.2026" can''t be passed to parameter A_DATE of type DATE.%ORA-01%' ||
      '1 tests, 0 failed, 1 errored%'
    );
  end;

end;
/
