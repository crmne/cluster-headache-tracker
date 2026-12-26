# Hotwire Native navigation endpoint
class RecedeHistoricalLocationsController < ApplicationController
  allow_without_health_data_consent
  allow_with_identifying_username

  def show
    if helpers.native_app_with_tabs?
      # The page this leads to shows the message, not this one
      flash.keep
      render layout: false
    else
      redirect_to headache_logs_path
    end
  end
end
