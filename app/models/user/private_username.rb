# An account holds health data, so nothing in it may say who the person is. The
# username is the only thing they could give away, so it can't be an email
# address, and it's stored encrypted: deterministically, so signing in can look
# it up.
#
# Usernames chosen before this rule can still be one. Their owners are asked for
# another the next time they use the app (PrivateUsernameRequired) and are
# written to (UsernameNoticesMailer). Those who haven't changed it GRACE_PERIOD
# later get a made-up one, and can still sign in with the address they know.
module User::PrivateUsername
  extend ActiveSupport::Concern

  # Anything with an @, and addresses typed without it ("jane.doegmail.com")
  IDENTIFYING = /@|(?:gmail|googlemail|hotmail|outlook|icloud|yahoo|gmx|protonmail)\.[a-z]{2,}/i

  GRACE_PERIOD = 30.days

  included do
    # Rows from before are encrypted by `bin/rails encryption:encrypt`. Once
    # `encryption:verify` passes in production, support_unencrypted_data goes.
    encrypts :username, deterministic: true, support_unencrypted_data: true

    validate :username_identifies_nobody, if: :will_save_change_to_username?
  end

  class_methods do
    # The people we haven't told yet
    def awaiting_username_notice
      where(username_notice_sent_at: nil).select(&:identifying_username?)
    end

    # The people who were told and had the time to choose another
    def overdue_for_private_username
      where(username_notice_sent_at: ..GRACE_PERIOD.ago).select(&:identifying_username?)
    end

    # Finds the account whose identifying username was replaced by a made-up one
    def find_by_former_username(username)
      find_by(username: User::MadeUpUsername.for(username)) if username.to_s.match?(IDENTIFYING)
    end
  end

  def identifying_username?
    username_in_database.to_s.match?(IDENTIFYING)
  end

  # Records that they've been told. A username that isn't a whole address, like
  # "@jane", can't be written to: its owner is only told in the app.
  def send_username_notice
    transaction do
      touch :username_notice_sent_at
      UsernameNoticesMailer.choose_another(self).deliver_later if username_reachable?
    end
  end

  def replace_identifying_username
    update!(username: User::MadeUpUsername.for(username)) if identifying_username?
  end

  private
    def username_reachable?
      username.match?(URI::MailTo::EMAIL_REGEXP) && username.split("@").last.include?(".")
    end

    def username_identifies_nobody
      errors.add :username, :identifying if username.to_s.match?(IDENTIFYING)
    end
end
