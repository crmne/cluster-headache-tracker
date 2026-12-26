# Gives everyone still using an email address as their username a made-up one,
# once they've been told and had the time to choose their own.
class ReplaceIdentifyingUsernamesJob < ApplicationJob
  def perform
    User.overdue_for_private_username.each(&:replace_identifying_username)
  end
end
