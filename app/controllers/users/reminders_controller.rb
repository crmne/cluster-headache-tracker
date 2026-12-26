class Users::RemindersController < ApplicationController
  before_action :authenticate_user!

  def update
    if current_user.remind(params[:kind], at: params[:time_of_day])
      current_user.update!(time_zone: Current.time_zone&.name)
      redirect_to settings_path, notice: t(".updated")
    else
      redirect_to settings_path, alert: t(".failed")
    end
  end
end
