class ShadowsController < ApplicationController
  before_action :authenticate_user!
  before_action :set_shadow, only: %i[ edit update destroy ]

  def create
    current_user.shadows.create!

    redirect_to headache_logs_url, notice: t(".created"), status: :see_other
  end

  def edit
  end

  def update
    if @shadow.update(shadow_params)
      redirect_to headache_logs_url, notice: t(".updated"), status: :see_other
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @shadow.destroy!

    redirect_to headache_logs_url, notice: t(".deleted"), status: :see_other
  end

  private
    def set_shadow
      @shadow = current_user.shadows.find(params[:id])
    end

    def shadow_params
      params.expect(shadow: [ :noticed_at ])
    end
end
