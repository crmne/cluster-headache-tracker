class Users::SessionsController < Devise::SessionsController
  def create
    super do |resource|
      tell_new_username(resource)

      if resource.persisted? && helpers.native_app_with_tabs?
        # For Hotwire Native app with tabs, redirect to recede_historical_location
        redirect_to "/recede_historical_location" and return
      end
    end
  end

  # Someone who signed in with the address they used as a username before it was
  # replaced (User::PrivateUsername) needs to know the new one.
  def tell_new_username(user)
    if User.find_by_former_username(params.dig(:user, :username)) == user
      flash[:notice] = t("users.sessions.create.new_username", username: user.username)
    end
  end

  def after_sign_in_path_for(resource)
    headache_logs_path(locale: nil)
  end

  def after_sign_out_path_for(scope)
    # For Hotwire Native app with tabs, go to headache_logs to trigger auth flow
    if helpers.native_app_with_tabs?
      headache_logs_path(locale: nil)
    else
      # Back to the home page in the language they were using
      root_path(locale: I18n.locale.to_s.presence_in(AiVisibleContent::TRANSLATED_LOCALES))
    end
  end
end
