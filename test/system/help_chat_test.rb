require "application_system_test_case"

class HelpChatSystemTest < ApplicationSystemTestCase
  setup do
    @app = Capybara.app
    Capybara.app = ChatwootStandIn.new(@app)
    users(:one).update!(welcome_seen_at: Time.current, last_seen_changelog: ChangelogEntry.current.key)
    sign_in users(:one)
  end

  teardown do
    Capybara.app = @app
  end

  test "opens under the question mark, keeps working from page to page, and shows an answer as a dot" do
    visit headache_logs_url

    with_help_chat(url: page.server.base_url) do
      visit headache_logs_url
      open_help
      assert_chat_for users(:one)
      close_help

      click_link "Charts", match: :first
      assert_current_path charts_path
      open_help
      close_help

      execute_script "document.getElementById('chatwoot_live_chat_widget').contentWindow.postMessage('answer', '*')"
      assert_selector ".navbar .help-dot"
      open_help
      assert_no_selector ".navbar .help-dot"
    end
  end

  test "signing out closes the chat and forgets whose it was" do
    visit headache_logs_url

    with_help_chat(url: page.server.base_url) do
      visit headache_logs_url
      click_link "Account", match: :first
      assert_current_path settings_path
      find(".navbar .help-button").click
      assert_chat_for users(:one)

      click_button "Sign out"
      assert_selector "#cw-widget-holder.woot--hide", visible: :all
      find("footer a", text: "Ask a question").click
      within_frame("chatwoot_live_chat_widget") do
        assert_text "Chat window"
        assert_no_text users(:one).support_identifier
      end
    end
  end

  test "opens the questions page when the chat doesn't load" do
    visit headache_logs_url

    with_help_chat(url: "#{page.server.base_url}/nowhere") do
      visit headache_logs_url
      find(".navbar .help-button").click

      assert_current_path faq_path
    end
  end

  private
    def open_help
      find(".navbar .help-button").click
      assert_selector "#cw-widget-holder:not(.woot--hide) iframe"
    end

    def close_help
      find(".navbar .help-button").click
      assert_selector "#cw-widget-holder.woot--hide", visible: :all
    end

    def assert_chat_for(user)
      within_frame("chatwoot_live_chat_widget") { assert_text "Chat window for #{user.support_identifier}" }
    end
end
