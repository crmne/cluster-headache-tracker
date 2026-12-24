class Users::PushSubscriptionsController < ApplicationController
  before_action :authenticate_user!

  # The browser may have been someone else's before: the subscription follows whoever is signed in.
  def create
    subscription = PushSubscription.find_or_initialize_by(endpoint_digest: PushSubscription.digest(subscription_params[:endpoint]))

    if subscription.update(subscription_params.merge(user: current_user, locale: I18n.locale))
      head :created
    else
      head :unprocessable_entity
    end
  end

  private
    def subscription_params
      params.expect(push_subscription: %i[ endpoint p256dh_key auth_key ])
    end
end
