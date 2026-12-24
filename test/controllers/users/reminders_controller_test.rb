require "test_helper"

class Users::RemindersControllerTest < ActionDispatch::IntegrationTest
  include WebPushTestHelper

  setup do
    @user = users(:one)
    sign_in @user
    cookies[:time_zone] = "Europe/Berlin"
  end

  test "Account offers reminders where they can be sent, but not in the apps yet" do
    get settings_url
    assert_select "#reminders", 0

    with_web_push do
      get settings_url
      assert_select "#reminders form[action='#{settings_reminder_path("check_in")}']"

      get settings_url, headers: { "User-Agent" => "ClusterHeadacheTracker; platform=ios; version=2.2.0; build=20200; Hotwire Native iOS" }
      assert_select "#reminders", 0
    end
  end

  test "picking a time and turning it off again" do
    patch settings_reminder_url("preventives"), params: { time_of_day: "08:00" }
    assert_redirected_to settings_path
    assert_equal "08:00", @user.reminders.sole.time_of_day
    assert_equal "Europe/Berlin", @user.reload.time_zone

    with_web_push do
      get settings_url
      assert_select "#reminders summary", /8:00 AM/
    end

    patch settings_reminder_url("preventives")
    assert_empty @user.reminders.reload
  end

  test "reminders follow someone who travels" do
    patch settings_reminder_url("preventives"), params: { time_of_day: "08:00" }

    cookies[:time_zone] = "Asia/Tokyo"
    get headache_logs_url

    assert_equal "Asia/Tokyo", @user.reload.time_zone
  end

  test "a made-up reminder changes nothing" do
    patch settings_reminder_url("horoscope"), params: { time_of_day: "08:00" }

    assert_redirected_to settings_path
    assert_empty @user.reminders.reload
  end

  test "a browser belongs to whoever is signed in on it" do
    params = { push_subscription: browser_params }

    post settings_push_subscription_url, params: params
    assert_response :created
    assert_equal @user, PushSubscription.sole.user

    sign_out @user
    sign_in users(:two)
    post settings_push_subscription_url, params: params

    assert_equal users(:two), PushSubscription.sole.user
  end

  test "an address that isn't a push service is refused" do
    post settings_push_subscription_url, params: { push_subscription: browser_params(endpoint: "https://example.org/a") }

    assert_response :unprocessable_entity
    assert_empty PushSubscription.all
  end
end
