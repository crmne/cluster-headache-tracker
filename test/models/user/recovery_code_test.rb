require "test_helper"

class User::RecoveryCodeTest < ActiveSupport::TestCase
  setup do
    @user = users(:one)
  end

  test "a code is easy to write down, and only its hash is kept" do
    code = @user.create_recovery_code

    assert_match(/\A([2-9A-HJKMNP-Z]{4}-){3}[2-9A-HJKMNP-Z]{4}\z/, code)
    assert @user.recovery_code?
    assert_not_includes @user.recovery_code_digest, code.delete("-")
  end

  test "the code sets a new password, once" do
    code = @user.create_recovery_code

    assert @user.recover_with(code.downcase.tr("-", " "), password: "brandnew123", password_confirmation: "brandnew123")
    assert @user.reload.valid_password?("brandnew123")
    assert_not @user.recover_with(code, password: "another123", password_confirmation: "another123")
  end

  test "a password that isn't accepted doesn't spend the code" do
    code = @user.create_recovery_code

    assert_not @user.recover_with(code, password: "brandnew123", password_confirmation: "different")
    assert @user.reload.recover_with(code, password: "brandnew123", password_confirmation: "brandnew123")
  end

  test "a wrong code, or none, changes nothing" do
    assert_not @user.recover_with("", password: "brandnew123", password_confirmation: "brandnew123")

    @user.create_recovery_code
    assert_not @user.recover_with("AAAA-BBBB-CCCC-DDDD", password: "brandnew123", password_confirmation: "brandnew123")
    assert @user.reload.valid_password?("password123")
  end

  test "a new code replaces the old one" do
    old = @user.create_recovery_code
    @user.create_recovery_code

    assert_not @user.recover_with(old, password: "brandnew123", password_confirmation: "brandnew123")
  end
end
