# Right after an attack: what helped and what set it off, while it's fresh
class HeadacheLogs::WrapUpsController < ApplicationController
  before_action :authenticate_user!, :set_headache_log
  allow_with_identifying_username

  def show
  end

  def update
    @headache_log.update!(wrap_up_params)

    redirect_to headache_logs_url, notice: t(".saved"), status: :see_other
  end

  private
    def set_headache_log
      @headache_log = current_user.headache_logs.find(params[:headache_log_id])
    end

    def wrap_up_params
      params.expect(headache_log: [ :side, :notes, trigger_list: [] ])
    end
end
