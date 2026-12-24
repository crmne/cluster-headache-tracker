class Users::SettingsController < ApplicationController
  before_action :authenticate_user!
  allow_without_health_data_consent
  allow_with_identifying_username

  def show
  end
end
