# Asks people whose username is an email address for another one. They're signed
# in and only here because of that username, so it doesn't take their password.
class Users::PrivateUsernamesController < ApplicationController
  before_action :authenticate_user!
  before_action :redirect_to_logs, unless: -> { current_user.identifying_username? }
  allow_with_identifying_username

  def show
  end

  def update
    if current_user.update(username: params.expect(user: [ :username ])[:username])
      redirect_after_update
    else
      render :show, status: :unprocessable_entity
    end
  end

  private
    def redirect_to_logs
      redirect_to headache_logs_path
    end

    def redirect_after_update
      if helpers.native_app_with_tabs?
        # Rebuilds every tab, since each was sent here
        redirect_to "/recede_historical_location"
      else
        redirect_to stored_location_for(:user) || headache_logs_path, notice: t("users.private_usernames.update.updated", username: current_user.username)
      end
    end
end
