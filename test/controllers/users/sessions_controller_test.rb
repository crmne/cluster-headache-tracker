require "test_helper"

class Users::SessionsControllerTest < ActionDispatch::IntegrationTest
  test "signing in with an address that was replaced works and says the new username" do
    user = users(:one)
    user.username = "jane@example.com"
    user.save!(validate: false)
    user.replace_identifying_username

    post user_session_url, params: { user: { username: "jane@example.com", password: "password123" } }

    assert_redirected_to headache_logs_path
    assert_match user.reload.username, flash[:notice]
  end

  test "the apps show the new username after their extra redirect" do
    user = users(:one)
    user.username = "jane@example.com"
    user.save!(validate: false)
    user.replace_identifying_username
    app = { "User-Agent" => "ClusterHeadacheTracker; platform=ios; version=2.1.0; build=1; Hotwire Native iOS" }

    post user_session_url, params: { user: { username: "jane@example.com", password: "password123" } }, headers: app
    assert_redirected_to "/recede_historical_location"
    get "/recede_historical_location", headers: app
    get headache_logs_url, headers: app

    assert_includes response.body, user.reload.username
  end

  test "the password is still needed" do
    user = users(:one)
    user.username = "jane@example.com"
    user.save!(validate: false)
    user.replace_identifying_username

    post user_session_url, params: { user: { username: "jane@example.com", password: "wrong" } }

    assert_response :unprocessable_entity
  end

  test "signing in with a username says nothing new" do
    post user_session_url, params: { user: { username: "testuser1", password: "password123" } }

    assert_not_includes flash[:notice].to_s, "made-up"
  end
end
