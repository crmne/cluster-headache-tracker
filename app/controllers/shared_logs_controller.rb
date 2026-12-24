class SharedLogsController < ApplicationController
  include ReportDownload

  allow_without_health_data_consent
  allow_with_identifying_username

  def index
    @share_token = ShareToken.active.find_by(token: params[:token])

    if @share_token.nil?
      render plain: t(".invalid"), status: :unauthorized
    elsif @share_token.paused?
      render plain: t(".paused"), status: :forbidden
    else
      show_shared_logs
    end
  end

  private
    def show_shared_logs
      @user = @share_token.user
      @headache_logs = @user.headache_logs.filtered_by(params).recent_first
      @headache_logs = @headache_logs.preload(medication_doses: :medication)
      @shadows = @user.shadows.filtered_by(params)

      respond_to do |format|
        format.html do
          @charts = @headache_logs.charts(params)
          @medication_insights = @user.medication_insights_for(@headache_logs, params)
        end
        format.pdf { send_report @headache_logs, shadows: @shadows }
      end
    end
end
