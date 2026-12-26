require "test_helper"

class Users::PrivateUsernamesControllerTest < ActionDispatch::IntegrationTest
  NATIVE_USER_AGENT = "ClusterHeadacheTracker; platform=ios; version=2.2.0; build=20200; Hotwire Native iOS; bridge-components: [alert button]"

  setup do
    @user = users(:one)
    @user.headache_logs.where(end_time: nil).update_all(end_time: Time.current)
    @user.username = "jane@example.com"
    @user.save!(validate: false)
    sign_in @user
  end

  test "someone whose username is an email address is asked for another" do
    get headache_logs_url

    assert_redirected_to private_username_path
    follow_redirect!
    assert_select "h1", "Choose a new username"
    assert_select "input[name='user[username]'][required]:not([value])"
  end

  test "choosing one returns to the page they asked for, still signed in" do
    get charts_url
    patch private_username_url, params: { user: { username: "night_owl" } }

    assert_redirected_to charts_path
    assert_equal "night_owl", @user.reload.username
    get headache_logs_url
    assert_response :success
  end

  test "another address, a taken name and an empty one are refused" do
    [ "other@example.com", "testuser2", "" ].each do |username|
      patch private_username_url, params: { user: { username: username } }

      assert_response :unprocessable_entity
      assert_select "[role=alert]"
      assert_equal "jane@example.com", @user.reload.username
    end
  end

  test "nobody is asked during an attack, and starting one always works" do
    get current_attack_url
    assert_response :success

    post current_attack_url, params: { intensity: 8 }
    get headache_logs_url
    assert_response :success

    delete current_attack_url
    get headache_logs_url
    assert_redirected_to private_username_path
  end

  test "nothing they save is held back" do
    assert_difference -> { @user.headache_logs.count } do
      post headache_logs_url, params: { headache_log: { start_time: 2.hours.ago, end_time: 1.hour.ago, intensity: 5 } }
    end
  end

  test "Settings, exports and public pages stay open" do
    [ settings_url, privacy_policy_url, headache_log_export_url(format: :csv) ].each do |url|
      get url
      assert_response :success, url
    end
  end

  test "choosing one in the apps rebuilds their tabs" do
    patch private_username_url, params: { user: { username: "night_owl" } }, headers: { "User-Agent" => NATIVE_USER_AGENT }

    assert_redirected_to "/recede_historical_location"
  end

  test "people whose username is fine can't change it here without their password" do
    sign_in users(:two)

    get private_username_url
    assert_redirected_to headache_logs_path

    patch private_username_url, params: { user: { username: "someone_else" } }
    assert_redirected_to headache_logs_path
    assert_equal "testuser2", users(:two).reload.username
  end

  test "the page is translated" do
    @user.update!(locale: "de")

    get private_username_url

    assert_select "h1", "Wählen Sie einen neuen Benutzernamen"
  end
end
