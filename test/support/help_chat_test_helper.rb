module HelpChatTestHelper
  def with_help_chat(url: HelpChat::URL)
    Rails.configuration.x.help_chat = { url: url, website_token: "website-token", hmac_token: "hmac-token" }
    yield
  ensure
    Rails.configuration.x.help_chat = nil
  end
end
