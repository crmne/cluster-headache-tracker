require "test_helper"

class ShareLinksControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:one)
    @user.headache_logs.destroy_all
    sign_in @user
  end

  test "the report covers the current cycle" do
    travel_to Time.zone.local(2026, 12, 24, 12) do
      log_attack_on Date.new(2026, 6, 1)
      log_attack_on Date.new(2026, 12, 20)
      log_attack_on Date.new(2026, 12, 23)

      get share_link_url

      assert_select "#report", /December 20 to December 24, 2 attacks/
      assert_select "#report a[aria-current=true]", "This cycle"
      assert_select "a[href='#{headache_log_print_path(start_time: "2026-12-20")}']"
      assert_select "#pdf_report_modal input[type=hidden][name=start_time][value='2026-12-20']"
    end
  end

  test "between cycles it covers the last three months" do
    travel_to Time.zone.local(2026, 12, 24, 12) do
      log_attack_on Date.new(2026, 10, 1)

      get share_link_url

      assert_select "#report", /September 24 to December 24, 1 attack/
      assert_select "#report a", text: "This cycle", count: 0
    end
  end

  test "covers the dates that were picked" do
    travel_to Time.zone.local(2026, 12, 24, 12) do
      log_attack_on Date.new(2026, 6, 1)

      get share_link_url(start_time: "2026-05-01", end_time: "2026-06-30")

      assert_select "#report details[open]"
      assert_select "#report", /May 1 to June 30, 1 attack/
    end
  end

  private
    def log_attack_on(date)
      @user.headache_logs.create!(start_time: date.in_time_zone + 2.hours, end_time: date.in_time_zone + 3.hours, intensity: 8)
    end
end
