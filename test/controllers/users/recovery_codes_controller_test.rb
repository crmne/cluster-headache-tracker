require "test_helper"

class Users::RecoveryCodesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:one)
    @user.headache_logs.where(end_time: nil).update_all(end_time: Time.current)
    sign_in @user
  end

  test "a new code is shown once and works" do
    post recovery_code_url

    assert_response :success
    assert_equal "no-store", response.headers["Cache-Control"]
    code = css_select("#recovery_code").text
    get recovery_code_url
    assert_not_includes response.body, code
    assert @user.reload.recover_with(code, password: "brandnew123", password_confirmation: "brandnew123")
  end

  test "Logs reminds people without a code, but not during an attack" do
    get headache_logs_url
    assert_select "#recovery_code_reminder a[href='#{recovery_code_path}']"

    @user.start_attack(intensity: 7)
    get headache_logs_url
    assert_select "#recovery_code_reminder", count: 0

    @user.end_current_attack
    @user.create_recovery_code
    get headache_logs_url
    assert_select "#recovery_code_reminder", count: 0
  end
end
