require "test_helper"

class HelpChatIntegrationTest < ActionDispatch::IntegrationTest
  test "the question mark opens the questions page without a chat" do
    sign_in users(:one)
    get headache_logs_url

    assert_select "a.help-button[href='#{faq_path}']:not([data-controller])"
  end

  test "the chat learns a code, the app and the language, and nothing else" do
    user = users(:one)
    sign_in user

    with_help_chat do
      get headache_logs_url

      assert_select "a.help-button[data-controller=help-chat]" do |(link)|
        assert_equal user.support_identifier, link["data-help-chat-identifier-value"]
        assert_equal({
          "name" => "Tracker user #{user.support_identifier.first(6).upcase}",
          "identifier_hash" => OpenSSL::HMAC.hexdigest("SHA256", "hmac-token", user.support_identifier),
          "custom_attributes" => { "app" => "Web", "language" => "en" }
        }, JSON.parse(link["data-help-chat-person-value"]))
        assert_not_includes link.to_s, user.username
        assert_not_includes link.to_s, "hmac-token"
      end
    end
  end

  test "people who can't sign in can ask too, as nobody" do
    with_help_chat do
      get new_user_session_url

      assert_select "footer a[data-controller=help-chat]:not([data-help-chat-identifier-value])", text: "Ask a question"
    end
  end

  test "the apps offer it in Account" do
    sign_in users(:one)

    with_help_chat do
      get settings_url, headers: { "User-Agent" => "ClusterHeadacheTracker; platform=ios; version=2.2.0; build=20200; Hotwire Native iOS; bridge-components: []" }

      assert_select "#about_links a[data-controller=help-chat]", text: /Ask a question/ do |(link)|
        assert_equal "iOS 2.2.0", JSON.parse(link["data-help-chat-person-value"]).dig("custom_attributes", "app")
      end
    end
  end

  test "the privacy policy mentions the chat only while there is one" do
    get privacy_policy_url
    assert_no_match(/help chat/i, response.body)

    with_help_chat { get privacy_policy_url }
    assert_match(/What you write in the help chat/, response.body)
    assert_match(/The help chat runs on our own server/, response.body)
    assert_match(/a bot answers first.*Chat with Work.*Microsoft, Google or Amazon/, response.body)
  end
end
