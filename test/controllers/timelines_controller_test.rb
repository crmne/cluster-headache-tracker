require "test_helper"

class TimelinesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:one)
    sign_in @user
  end

  test "shows attacks with their doses and standalone doses" do
    get timeline_url

    assert_response :success
    assert_select "nav[aria-label=View] a[aria-current=page]", "Everything"
    assert_select "nav[aria-label=View] a[href=?]", headache_logs_path, "Attacks"
    assert_select "#timeline_headache_log_#{headache_logs(:three).id}" do
      assert_select "li", text: /Oxygen/
      assert_select "[role=img][aria-label=?]", "2 doses during this attack"
    end
    assert_select "#timeline_medication_dose_#{medication_doses(:lithium_yesterday).id}", text: /Lithium/
    assert_select "#timeline_headache_log_#{headache_logs(:two).id}", count: 0
  end

  test "says which days had no attack, running quiet ones together" do
    travel_to Time.zone.local(2026, 12, 24, 12) do
      user = users(:carmine)
      user.headache_logs.create!(start_time: Time.zone.local(2026, 12, 22, 2), end_time: Time.zone.local(2026, 12, 22, 3), intensity: 8)
      user.headache_logs.create!(start_time: Time.zone.local(2026, 12, 15, 2), end_time: Time.zone.local(2026, 12, 15, 3), intensity: 6)
      sign_in user

      get timeline_url

      assert_select "#timeline > li h2" do |days|
        assert_equal [ "Today", "Yesterday", "Tuesday, December 22", "December 16 to December 21", "Tuesday, December 15" ], days.map(&:text)
      end
      assert_select "#timeline > li p", text: "No attack logged so far", count: 1
      assert_select "#timeline > li p", text: "No attack logged", count: 2
    end
  end

  test "pages back" do
    get timeline_url(before: headache_logs(:one).start_time.iso8601(6))

    assert_response :success
    assert_select "#timeline_headache_log_#{headache_logs(:one).id}", count: 0
    assert_select "#timeline_headache_log_#{headache_logs(:three).id}"
  end

  test "is empty for someone who hasn't logged anything" do
    sign_in users(:carmine)

    get timeline_url

    assert_select "p", text: /Nothing logged yet/
  end
end
