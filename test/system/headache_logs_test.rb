require "application_system_test_case"

class HeadacheLogsTest < ApplicationSystemTestCase
  include ActionView::RecordIdentifier

  setup do
    @user = users(:one)
    @user.update!(welcome_seen_at: Time.current, last_seen_changelog: ChangelogEntry.current.key)
    sign_in @user
  end

  test "visiting the index" do
    visit headache_logs_url
    assert_selector "#page_title", text: "Logs"
    assert_selector "#logs_summary"
    assert_selector "#headache_logs li a", count: 2
  end


  test "logging barometric pressure" do
    visit new_headache_log_url
    choose_pain 6
    find("summary", text: "Barometric pressure").click
    fill_in "headache_log[barometric_pressure]", with: "1004.6"
    click_button "Save attack"

    page.document.synchronize do
      raise Capybara::ExpectationNotMet unless @user.headache_logs.exists?(barometric_pressure: 1004.6)
    end

    visit headache_log_url(@user.headache_logs.find_by!(barometric_pressure: 1004.6))
    assert_text "1004.6 hPa"
  end

  test "opening the pdf report download" do
    visit headache_logs_url
    click_link "Share with your doctor"

    within("#report") { click_button "Download PDF" }

    within("dialog#pdf_report_modal[open]") do
      fill_in "Name shown on the report", with: "Alex Smith"
      fill_in "Prepared for", with: "Dr. Jones"
      find(".modal-action button", text: "Cancel").click
    end

    assert_no_selector "dialog#pdf_report_modal[open]"
  end

  test "marking ongoing headache as complete" do
    # Create an ongoing headache log
    log = headache_logs(:one)
    end_time = log.end_time
    log.update(end_time: nil)

    # Visit the headache logs page
    visit headache_logs_url

    within("#ongoing_headache_alert") { click_on "Open" }
    click_on "Add notes or another medication"
    assert_current_path edit_headache_log_path(log)

    # Fill in the end time
    fill_in "headache_log[end_time]", with: end_time

    # Submit the form and wait for the update
    click_button "Save attack"

    assert_no_selector "#ongoing_headache_alert"
    assert_selector "a#headache_log_#{log.id}", text: /1 h 59 min|2 h/
  end

  test "logging an attack somewhere else shows up in the open list" do
    visit headache_logs_url
    assert_selector "#headache_logs li a", count: 2

    @user.headache_logs.create!(start_time: 5.hours.ago, end_time: 4.hours.ago, intensity: 9)

    assert_selector "#headache_logs li a", count: 3
  end

  test "the new log form shows times and descriptions in the user's language and clock" do
    @user.update!(locale: "de", time_format: "24h")

    visit new_headache_log_url
    assert_selector "label", text: "Beginn"

    fill_in "headache_log[start_time]", with: Time.zone.parse("2026-03-14 19:05")
    assert_selector "[data-time-target=readout]", text: /14\. März? · 19:05/
    assert_no_selector "[data-time-target=readout]", text: /PM/

    choose_pain 9
    assert_text "als würde das Auge gleich platzen"
  end

  test "the new log form readout follows a 12-hour preference" do
    @user.update!(time_format: "12h")

    visit new_headache_log_url
    fill_in "headache_log[start_time]", with: Time.zone.parse("2026-03-14 19:05")
    assert_selector "[data-time-target=readout]", text: /7:05[[:space:]]PM/
  end

  test "an attack can't end before it started" do
    visit new_headache_log_url
    fill_in "headache_log[start_time]", with: Time.zone.parse("2026-03-14 19:05")
    fill_in "headache_log[end_time]", with: Time.zone.parse("2026-03-14 18:05")
    choose_pain 7
    click_button "Save attack"

    assert_current_path new_headache_log_path
    assert_not @user.headache_logs.exists?(intensity: 7, start_time: Time.zone.parse("2026-03-14 19:05"))

    fill_in "headache_log[end_time]", with: Time.zone.parse("2026-03-14 20:05")
    find("label", text: "Right", exact_text: true).click
    find("label", text: "Alcohol", exact_text: true).click if page.has_selector?("label", text: "Alcohol", exact_text: true, wait: 0)
    fill_in "Something else", with: "Heat, Red wine"
    click_button "Save attack"

    assert_text "Attack saved."
    attack = @user.headache_logs.find_by!(start_time: Time.zone.parse("2026-03-14 19:05"))
    assert_equal "right", attack.side
    assert_equal [ "Heat", "Red wine" ], attack.trigger_list.last(2)
  end

  test "sharing a link and turning it off" do
    @user.share_tokens.destroy_all
    visit share_link_url
    click_button "Create a link"
    assert_selector "input[aria-label=Link][value*='/shared_logs/']"

    click_button "Turn off"
    assert_button "Create a link"
    assert_empty @user.share_tokens.reload
  end

  private
    def choose_pain(level)
      find(".chip-level", text: level, exact_text: true).click
    end
end
