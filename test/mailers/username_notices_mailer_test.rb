require "test_helper"

class UsernameNoticesMailerTest < ActionMailer::TestCase
  test "asks for a new username at the address used as one" do
    mail = UsernameNoticesMailer.choose_another(User.new(username: "jane@example.com"))

    assert_equal [ "jane@example.com" ], mail.to
    assert_equal [ "hello@clusterheadachetracker.com" ], mail.from
    assert_equal "Please choose a new username", mail.subject
    assert_match new_user_session_url, mail.text_part.body.to_s
    assert_match "Please change it", mail.html_part.body.to_s
  end

  private
    def new_user_session_url
      Rails.application.routes.url_helpers.new_user_session_url(**ActionMailer::Base.default_url_options)
    end
end
