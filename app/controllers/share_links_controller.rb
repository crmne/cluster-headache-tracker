class ShareLinksController < ApplicationController
  before_action :authenticate_user!

  def show
    @share_token = current_user.current_share_token
    @periods = helpers.report_periods(HeadacheLog::Summary.new(current_user.headache_logs))
    @filters = report_filters
    @headache_logs = current_user.headache_logs.filtered_by(@filters)
  end

  def create
    current_user.share_tokens.create!

    redirect_to share_link_path, notice: t(".generated"), status: :see_other
  end

  def destroy
    current_user.share_tokens.destroy_all

    redirect_to share_link_path, notice: t(".expired"), status: :see_other
  end

  private
    # The report covers this cycle, or the last three months between cycles,
    # unless other dates are picked.
    def report_filters
      if params.values_at(:start_time, :end_time).any?(&:present?)
        params.permit(:start_time, :end_time).to_h.symbolize_keys.compact_blank
      else
        { start_time: @periods.values.first.to_s }
      end
    end
end
