class Admin::UsersController < Admin::BaseController
  def index
    @users = User.order(created_at: :desc)

    # Usernames are encrypted, so the database can't search them
    if params[:search].present?
      @users = @users.select { |user| user.username.downcase.include?(params[:search].strip.downcase) }
    end
  end

  def destroy
    user = User.find(params[:id])
    username = user.username
    user.destroy
    redirect_to admin_users_path, notice: "User #{username} has been deleted."
  end
end
