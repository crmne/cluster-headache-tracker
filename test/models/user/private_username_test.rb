require "test_helper"

class User::PrivateUsernameTest < ActiveSupport::TestCase
  include ActionMailer::TestHelper

  test "a username can't be an email address" do
    [ "jane@example.com", "Jane.Doe@Example.co.uk", "jane@example", "@jane", "janegmail.com", "jane.gmx.de" ].each do |username|
      user = User.new(username: username, password: "password123")

      assert_not user.valid?, username
      assert user.errors.of_kind?(:username, :identifying), username
    end
  end

  test "ordinary usernames are fine" do
    %w[ jane night_owl42 mr.dot gmail_hater outlook proton99 ].each do |username|
      assert User.new(username: username, password: "password123").valid?, username
    end
  end

  test "an account from before the rule keeps working until its username changes" do
    user = with_email_username(users(:one))

    assert user.identifying_username?
    assert user.update(locale: "it")
    assert_not user.update(username: "other@example.com")
    assert user.identifying_username?
    assert user.update(username: "night_owl")
    assert_not user.identifying_username?
  end

  test "people are told once, by email if their username is an address" do
    with_email_username(users(:one))
    with_email_username(users(:two), "@handle")
    with_email_username(users(:carmine), "jane@localhost")

    assert_enqueued_emails(1) { User.awaiting_username_notice.each(&:send_username_notice) }
    assert_empty User.awaiting_username_notice
  end

  test "a username nobody changed is replaced 30 days after telling them" do
    user = with_email_username(users(:one))
    told_later = with_email_username(users(:two), "joe@example.com")
    user.send_username_notice

    travel(29.days) { ReplaceIdentifyingUsernamesJob.perform_now }
    assert_equal "jane@example.com", user.reload.username

    travel(31.days) { ReplaceIdentifyingUsernamesJob.perform_now }
    assert_match(/\A[a-z]+-[a-z]+-\d{4}\z/, user.reload.username)
    assert_equal "joe@example.com", told_later.reload.username
  end

  test "someone whose address was replaced still signs in with it" do
    user = with_email_username(users(:one))
    user.replace_identifying_username

    assert_equal user, User.find_for_database_authentication(username: "jane@example.com")
    assert_equal user, User.find_for_database_authentication(username: user.username)
    assert_nil User.find_for_database_authentication(username: "joe@example.com")
  end

  test "made-up usernames are the same for the same address, and differ for others" do
    names = 200.times.map { |n| User::MadeUpUsername.for("person#{n}@example.com") }

    assert_equal names.size, names.uniq.size
    assert_equal User::MadeUpUsername.for("jane@example.com"), User::MadeUpUsername.for(" Jane@Example.com ")
    assert names.none? { |name| name.match?(User::PrivateUsername::IDENTIFYING) }
  end

  private
    def with_email_username(user, username = "jane@example.com")
      user.username = username
      user.save!(validate: false)
      user
    end
end
