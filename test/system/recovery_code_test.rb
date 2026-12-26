require "application_system_test_case"

class RecoveryCodeTest < ApplicationSystemTestCase
  setup do
    @user = users(:one)
    @user.headache_logs.where(end_time: nil).update_all(end_time: Time.current)
    @user.update!(welcome_seen_at: Time.current, last_seen_changelog: ChangelogEntry.current.key)
  end

  test "writing down a code, then using it after forgetting the password" do
    sign_in @user
    visit headache_logs_url
    within("#recovery_code_reminder") { click_link "Create my code" }
    click_button "Create my code"

    code = find("#recovery_code").text
    click_link "I've written it down"
    assert_current_path headache_logs_path
    assert_no_selector "#recovery_code_reminder"

    Warden.test_reset!
    Capybara.reset_sessions!
    visit new_user_session_url
    click_link "Forgot your password?"
    fill_in "Username", with: @user.username
    fill_in "Recovery code", with: code.downcase
    fill_in "New password", with: "brandnew123"
    fill_in "Repeat the new password", with: "brandnew123"
    click_button "Set the new password"

    assert_text "Your new password is set"
    assert @user.reload.valid_password?("brandnew123")
  end

  test "the reminder on Logs can be put off" do
    sign_in @user
    visit headache_logs_url

    within("#recovery_code_reminder") { click_button "Not now" }
    assert_no_selector "#recovery_code_reminder"
  end
end
