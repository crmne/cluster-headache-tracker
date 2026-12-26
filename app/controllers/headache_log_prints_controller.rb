class HeadacheLogPrintsController < ApplicationController
  include ReportDownload

  before_action :authenticate_user!

  def show
    @headache_logs = current_user.headache_logs.filtered_by(params).preloading_photos.recent_first.preload(medication_doses: :medication)
    @shadows = current_user.shadows.filtered_by(params)

    respond_to do |format|
      format.html do
        @charts = @headache_logs.charts(params)
        @medication_insights = current_user.medication_insights_for(@headache_logs, params)
      end
      format.pdf { send_report @headache_logs, shadows: @shadows }
    end
  end
end
