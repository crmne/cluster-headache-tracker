# "Did this attack end?" for one left open: roughly how long it lasted
class HeadacheLogs::EndingsController < ApplicationController
  before_action :authenticate_user!
  allow_with_identifying_username

  def create
    if current_user.headache_logs.ongoing.find(params[:headache_log_id]).end_after(params[:minutes].to_i)
      redirect_to headache_logs_url, notice: t(".ended"), status: :see_other
    else
      redirect_to edit_headache_log_url(params[:headache_log_id]), status: :see_other
    end
  end
end
