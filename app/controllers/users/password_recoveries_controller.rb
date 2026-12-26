# Forgotten passwords: a username and its recovery code set a new one.
class Users::PasswordRecoveriesController < ApplicationController
  before_action :redirect_signed_in_people

  def new
    @user = User.new
  end

  def create
    @user = User.find_for_database_authentication(username: recovery_params[:username].to_s.strip.downcase) || User.new

    if @user.recover_with(recovery_params[:recovery_code], password: recovery_params[:password], password_confirmation: recovery_params[:password_confirmation])
      sign_in @user
      redirect_to recovery_code_path, notice: t(".recovered")
    else
      render :new, status: :unprocessable_entity
    end
  end

  private
    def redirect_signed_in_people
      redirect_to settings_path if user_signed_in?
    end

    def recovery_params
      params.expect(user: %i[ username recovery_code password password_confirmation ])
    end
end
