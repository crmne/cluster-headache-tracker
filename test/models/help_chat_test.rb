require "test_helper"

class HelpChatTest < ActiveSupport::TestCase
  test "is only there when it's set up" do
    assert_not HelpChat.available?
    with_help_chat { assert HelpChat.available? }
  end

  test "the recorded script is the pinned one" do
    assert_equal HelpChat::SCRIPT_INTEGRITY, "sha384-#{Digest::SHA384.base64digest(file_fixture("chatwoot/sdk.js").binread)}"
  end

  test "people are known by a code that doesn't say who they are" do
    user = users(:one)

    assert_match(/\A\h{64}\z/, user.support_identifier)
    assert_not_equal user.support_identifier, users(:two).support_identifier
    assert_equal user, User.find_by_support_identifier(user.support_identifier)
    assert_nil User.find_by_support_identifier("someone else")
  end
end
