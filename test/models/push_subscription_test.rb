require "test_helper"

class PushSubscriptionTest < ActiveSupport::TestCase
  include WebPushTestHelper

  test "only the browsers' own push services are written to" do
    %w[ https://fcm.googleapis.com/fcm/send/a https://web.push.apple.com/a https://updates.push.services.mozilla.com/wpush/v2/a https://wns2-by3p.notify.windows.com/w/?token=a ].each do |endpoint|
      assert users(:one).push_subscriptions.new(browser_params(endpoint: endpoint, locale: "en")).valid?, endpoint
    end

    [ "http://fcm.googleapis.com/a", "https://fcm.googleapis.com:8080/a", "https://localhost/a", "https://169.254.169.254/latest", "https://evilfcm.googleapis.com.example.org/a",
      "https://notnotify.windows.com/a", "https://user@example.org/a", "nonsense here", "" ].each do |endpoint|
      assert_not users(:one).push_subscriptions.new(browser_params(endpoint: endpoint, locale: "en")).valid?, endpoint
    end
  end

  test "a browser that's gone is forgotten" do
    subscription = users(:one).push_subscriptions.create!(browser_params(locale: "en"))

    travel 1.day
    record_pushes(error: gone) { subscription.push("preventives") }

    assert_not PushSubscription.exists?(subscription.id)
  end

  test "a browser that was only just added is kept, even if its push service doesn't know it yet" do
    subscription = users(:one).push_subscriptions.create!(browser_params(locale: "en"))

    record_pushes(error: gone) { subscription.push("preventives") }

    assert PushSubscription.exists?(subscription.id)
  end

  test "a push service that doesn't answer loses nothing" do
    subscription = users(:one).push_subscriptions.create!(browser_params(locale: "en"))

    record_pushes(error: Net::OpenTimeout.new) { subscription.push("preventives") }

    assert PushSubscription.exists?(subscription.id)
  end

  test "the address is encrypted" do
    subscription = users(:one).push_subscriptions.create!(browser_params(locale: "en"))

    assert_not_includes subscription.ciphertext_for(:endpoint), "googleapis"
  end

  test "browsers get the key without padding, which they refuse" do
    with_web_push { assert_match(/\A[\w-]{87}\z/, PushSubscription.public_key) }
  end

  test "a message is encrypted for the browser and signed with our key" do
    with_web_push do
      request = WebPush::Request.new(message: "{}", subscription: { endpoint: "https://fcm.googleapis.com/a", keys: browser_params.slice(:p256dh_key, :auth_key).transform_keys({ p256dh_key: :p256dh, auth_key: :auth }) },
        vapid: { subject: "https://clusterheadachetracker.com", **PushSubscription.keys })

      assert_match(/\Avapid t=/, request.headers["Authorization"])
    end
  end

  private
    def gone = WebPush::ExpiredSubscription.new(Struct.new(:body, :inspect).new("", "410"), "fcm.googleapis.com")
end
