require "test_helper"

class Users::PasswordRecoveriesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:one)
    @code = @user.create_recovery_code
  end

  test "signing in offers the way back" do
    get new_user_session_url
    assert_select "a[href='#{new_password_recovery_path}']", "Forgot your password?"

    get new_password_recovery_url
    assert_response :success
  end

  test "the username and its code set a new password and sign in" do
    recover username: "testuser1", recovery_code: @code

    assert_redirected_to recovery_code_path
    follow_redirect!
    assert_response :success
    assert @user.reload.valid_password?("brandnew123")
    assert_not @user.recovery_code?
  end

  test "someone else's code, a wrong username and an account without a code are refused alike" do
    [ [ "testuser2", @code ], [ "nobody", @code ], [ "testuser1", "" ], [ "", "" ] ].each do |username, code|
      recover username: username, recovery_code: code

      assert_response :unprocessable_entity
      assert_select "[role=alert]", /don.t belong together/
    end
    assert @user.reload.valid_password?("password123")
  end

  test "recovery codes stay out of the logs and error reports" do
    filter = ActiveSupport::ParameterFilter.new(Rails.application.config.filter_parameters)

    assert_equal "[FILTERED]", filter.filter("user" => { "recovery_code" => @code }).dig("user", "recovery_code")
  end

  test "the page is translated" do
    get new_password_recovery_url(locale: "es")

    assert_select "h2", "¿Has olvidado tu contraseña?"
  end

  private
    def recover(username:, recovery_code:)
      post password_recovery_url, params: { user: { username:, recovery_code:, password: "brandnew123", password_confirmation: "brandnew123" } }
    end
end
