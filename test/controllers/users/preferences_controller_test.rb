require "test_helper"

class Users::PreferencesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:one)
    sign_in @user
  end

  test "settings offer the language and time format preferences" do
    get settings_url

    assert_select "#preferences input[type=hidden][name='user[locale]']", count: 5
    assert_select "#preferences input[type=hidden][name='user[time_format]']", count: 3
    assert_select "#preferences button[aria-pressed=true]", text: "Automatic", count: 2
  end

  test "saves the language and time format" do
    patch settings_preferences_url, params: { user: { locale: "de", time_format: "12h" } }

    assert_redirected_to settings_url
    assert_equal "de", @user.reload.locale
    assert_equal "12h", @user.time_format
    assert_equal "Gespeichert.", flash[:notice]
  end

  test "light or dark follows the device until someone picks one" do
    get settings_url
    assert_select "html:not([data-theme])"
    assert_select "meta[name=theme-color][media]", count: 2

    patch settings_preferences_url, params: { user: { appearance: "dark" } }
    get settings_url
    assert_select "html[data-theme=dark]"
    assert_select "body[data-appearance=dark]"
    assert_select "meta[name=theme-color][content='#111827']:not([media])", count: 1

    patch settings_preferences_url, params: { user: { appearance: "" } }
    assert_nil @user.reload.appearance
  end

  test "the apps match their bars to the appearance" do
    @user.update!(appearance: "light")

    get settings_url, headers: { "User-Agent" => "ClusterHeadacheTracker; platform=ios; version=2.2.0; build=20200; Hotwire Native iOS; bridge-components: [theme]" }

    assert_select "body[data-bridge--theme-theme-value=light]"
  end

  test "blank choices go back to automatic" do
    @user.update!(locale: "it", time_format: "24h")

    patch settings_preferences_url, params: { user: { locale: "", time_format: "" } }

    assert_nil @user.reload.locale
    assert_nil @user.time_format
  end

  test "rejects unsupported languages" do
    patch settings_preferences_url, params: { user: { locale: "xx" } }

    assert_response :unprocessable_entity
    assert_nil @user.reload.locale
  end

  test "requires sign in" do
    sign_out @user

    patch settings_preferences_url, params: { user: { locale: "de" } }

    assert_redirected_to new_user_session_url
  end
end
