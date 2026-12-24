class Users::WelcomeAcknowledgementsController < ApplicationController
  before_action :authenticate_user!

  def create
    current_user.update!(welcome_seen_at: Time.current, last_seen_changelog: ChangelogEntry.current.key)
    redirect_back fallback_location: headache_logs_path
  end
end
