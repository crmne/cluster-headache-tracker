class Users::RecoveryCodesController < ApplicationController
  before_action :authenticate_user!
  allow_without_health_data_consent

  def show
  end

  # Shows the new code once. The one before it stops working.
  def create
    no_store
    @recovery_code = current_user.create_recovery_code
  end
end
