class HeadacheLogsController < ApplicationController
  before_action :authenticate_user!
  before_action :set_headache_log, only: %i[ show edit update destroy ]

  def index
    @headache_logs = filtered_headache_logs.preloading_photos.recent_first.preload(medication_doses: :medication)
    @shadows = current_user.shadows.filtered_by(params).recent_first
    @headache_logs_awaiting_review = current_user.headache_logs.awaiting_dose_review.recent_first.includes(medication_doses: :medication).limit(3)
    @due_medications = current_user.medications.active.scheduled.alphabetically.select(&:due?)
    @summary = HeadacheLog::Summary.new(current_user.headache_logs)

    # Form submissions redirect here and accept Turbo Streams, but they must
    # land on the full page (with its notice), not update the form in place.
    respond_to do |format|
      format.html
      format.json
    end
  end

  def show
    @pain_curve = HeadacheLog::PainCurve.new(@headache_log)
  end

  def new
    @headache_log = current_user.headache_logs.new

    if quick_log?
      render :quick
    end
  end

  def edit
  end

  def create
    @headache_log = current_user.headache_logs.build(headache_log_params)

    if @headache_log.save
      redirect_to headache_logs_url, notice: t(".created"), status: :see_other
    else
      render :new, status: :unprocessable_entity
    end
  end

  def update
    if @headache_log.update(headache_log_params)
      redirect_to headache_logs_url, notice: t(".updated"), status: :see_other
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @headache_log.destroy!

    redirect_to headache_logs_url, notice: t(".deleted"), status: :see_other
  end

  private
    # The installed apps' New tab opens this page, so there it starts an attack, like + does on the web.
    def quick_log?
      params[:quick].present? || (helpers.native_app_with_tabs? && params[:past].blank?)
    end

    def filtered_headache_logs
      current_user.headache_logs.filtered_by(params)
    end

    def headache_log_params
      params.expect(headache_log: [ :start_time, :end_time, :intensity, :notes, :triggers, :side, :barometric_pressure, trigger_list: [], photos: [],
        medication_doses_attributes: [ [ :id, :medication_id, :medication_name, :medication_kind, :taken_at, :amount, :unit,
          :duration_minutes, :effectiveness, :minutes_to_relief, :_destroy ] ] ])
    end

    def set_headache_log
      @headache_log = current_user.headache_logs.find(params[:id])
    end
end
