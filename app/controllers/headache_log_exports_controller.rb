class HeadacheLogExportsController < ApplicationController
  before_action :authenticate_user!
  allow_without_health_data_consent
  allow_with_identifying_username

  def show
    send_data current_user.headache_logs.to_csv, filename: "headache_logs-#{Date.current}.csv"
  end
end
