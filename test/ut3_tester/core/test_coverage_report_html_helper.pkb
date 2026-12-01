create or replace package body test_coverage_report_html_helper is

  gc_support_link constant varchar2(4000) :=
    '<a href="' || ut3_develop.ut_utils.gc_support_url || '">' || ut3_develop.ut_utils.gc_support_text || '</a>';

  function get_index(a_support_info boolean) return clob is
    l_coverage_data ut3_develop.ut_coverage.t_coverage;
  begin
    return ut3_develop.ut_utils.table_to_clob(
      ut3_develop.ut_coverage_report_html_helper.get_index(
        a_coverage_data => l_coverage_data,
        a_assets_path   => null,
        a_support_info  => a_support_info
      )
    );
  end;

  procedure index_includes_support_link is
  begin
    ut.expect( get_index(a_support_info => true) ).to_be_like( '%<div id="footer">%' || gc_support_link || '%</div>%' );
  end;

  procedure index_omits_support_link is
  begin
    ut.expect( get_index(a_support_info => false) ).not_to_be_like( '%' || ut3_develop.ut_utils.gc_support_url || '%' );
  end;

end;
/
