# Signed-in people whose username is an email address (User::PrivateUsername) are
# asked for another before they go on. Only pages they open are held back, never
# something they're saving, and never during an attack: starting, following and
# ending one always works.
module PrivateUsernameRequired
  extend ActiveSupport::Concern

  included do
    before_action :require_private_username, if: :private_username_missing?
  end

  class_methods do
    def allow_with_identifying_username(**options)
      skip_before_action :require_private_username, **options
    end
  end

  private
    def private_username_missing?
      user_signed_in? && !devise_controller? && request.get? && request.format.html? &&
        current_user.identifying_username? && current_user.current_attack.nil?
    end

    def require_private_username
      store_location_for :user, request.fullpath
      redirect_to private_username_path
    end
end
