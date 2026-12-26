require "test_helper"

class ChartsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:one)
    sign_in @user
  end

  test "draws the attacks" do
    get charts_url

    assert_response :success
    assert_select "#attacks_fact"
    assert_select "#attacks_chart h2", "Attacks per week"
    assert_select "#time_of_day_chart [data-hours-each]", count: 3
    assert_select "#pain_chart"
    assert_select "#triggers_chart"
  end

  test "shows the calendar and every cycle" do
    get charts_url

    assert_select "#attack_calendar [data-date='#{Date.current.iso8601}'][data-attacks='1']"
    assert_select "#cycle_count dd", text: "1"
    assert_select "#cycles_table tbody tr", count: 1
    assert_select "#cycles_table tbody tr td", text: "Ongoing"
  end

  test "starts with the current cycle, and All shows the rest" do
    log_attacks "2026-01-01 02:00", "2026-03-01 02:00", "2026-03-04 02:00"

    travel_to Time.zone.parse("2026-03-05 12:00") do
      get charts_url
      assert_select "#attacks_fact dd", text: "2"
      assert_select "#cycles_table tbody tr", count: 2
      assert_select "nav a[aria-current=true]", text: "This cycle"

      get charts_url(period: "all")
      assert_select "#attacks_fact dd", text: "3"
      assert_select "nav a[aria-current=true]", text: "All"
    end
  end

  test "between cycles, starts with everything" do
    log_attacks "2026-01-01 02:00", "2026-02-01 02:00"

    travel_to Time.zone.parse("2026-04-05 12:00") do
      get charts_url
      assert_select "#attacks_fact dd", text: "2"
    end
  end

  test "says so when no attack matches" do
    get charts_url(start_time: "2001-01-01", end_time: "2001-02-01")

    assert_response :success
    assert_select "p", "No attacks in this period."
  end

  test "requires signing in" do
    sign_out @user
    get charts_url
    assert_redirected_to new_user_session_path
  end

  test "follows the browser language" do
    get charts_url, headers: { "Accept-Language" => "de-DE,de;q=0.9,en;q=0.8" }

    assert_select "#attacks_chart h2", "Attacken pro Woche"
  end

  test "says how often each medication helped, and how regularly preventives were taken" do
    get charts_url(period: "all")

    assert_select "#medication_insights li", text: /Oxygen\s+helped \d+ of \d+ times/
    assert_select "#adherence_chart"
  end

  private
    def log_attacks(*starts)
      @user.headache_logs.destroy_all
      starts.each { |start| @user.headache_logs.create!(start_time: Time.zone.parse(start), end_time: Time.zone.parse(start) + 1.hour, intensity: 7) }
    end
end
