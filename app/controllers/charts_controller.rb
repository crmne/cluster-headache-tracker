class ChartsController < ApplicationController
  before_action :authenticate_user!

  def index
    @summary = HeadacheLog::Summary.new(current_user.headache_logs)
    start_with_this_cycle

    @headache_logs = current_user.headache_logs.filtered_by(params)
    @charts = @headache_logs.charts(params)
    @shadows = current_user.shadows.filtered_by(params)
    @cycles = current_user.headache_logs.cycles
    @medication_insights = current_user.medication_insights_for(@headache_logs, params)
  end

  private
    # During a cycle, that's what people come to look at. "All" asks for the rest.
    def start_with_this_cycle
      if @summary.day_of_cycle && params[:period] != "all" && !helpers.filtering_logs?
        params[:start_time] = @summary.cycle.start_on.to_s
      end
    end
end
