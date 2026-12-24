class ShadowExportsController < ApplicationController
  before_action :authenticate_user!
  allow_without_health_data_consent
  allow_with_identifying_username

  def show
    send_data current_user.shadows.to_csv, filename: "shadows-#{Date.current}.csv"
  end
end
