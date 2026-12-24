# Keys to sign with, and a browser that can receive: what it gets is decrypted, never sent.
module WebPushTestHelper
  Sent = Data.define(:endpoint, :message)

  def with_web_push
    Rails.configuration.x.web_push = WebPush.generate_key.then { |key| { public_key: key.public_key, private_key: key.private_key } }
    yield
  ensure
    Rails.configuration.x.web_push = nil
  end

  def browser_params(endpoint: "https://fcm.googleapis.com/fcm/send/abc", **)
    curve = OpenSSL::PKey::EC.generate("prime256v1")

    { endpoint: endpoint, p256dh_key: Base64.urlsafe_encode64(curve.public_key.to_bn.to_s(2)), auth_key: Base64.urlsafe_encode64(SecureRandom.bytes(16)), ** }
  end

  # Runs the block with pushes recorded, or answered with the error given.
  def record_pushes(error: nil)
    sent = []
    original = WebPush.method(:payload_send)
    WebPush.define_singleton_method(:payload_send) do |message:, endpoint:, **|
      raise error if error
      sent << Sent.new(endpoint, JSON.parse(message))
    end
    yield
    sent
  ensure
    WebPush.define_singleton_method(:payload_send, original)
  end
end
