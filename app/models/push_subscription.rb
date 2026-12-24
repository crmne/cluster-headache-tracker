# A browser that shows someone's reminders. The message is encrypted for that
# browser, so the push service passing it on (Google's, Apple's, Mozilla's or
# Microsoft's) can't read it, and it says nothing about headaches anyway: it
# can light up on a locked phone.
class PushSubscription < ApplicationRecord
  # Browsers name the address to send to, so only their own services are allowed.
  SERVICES = %w[ fcm.googleapis.com push.apple.com push.services.mozilla.com notify.windows.com ].freeze
  # For its first seconds, Google can answer that a new browser is already gone.
  SETTLING_IN = 5.minutes
  TIMEOUTS = { open_timeout: 5, ssl_timeout: 5, read_timeout: 5 }.freeze

  belongs_to :user

  encrypts :endpoint, :p256dh_key, :auth_key

  before_validation { self.endpoint_digest = self.class.digest(endpoint) }

  validates :endpoint, length: { maximum: 2000 }
  validates :p256dh_key, :auth_key, presence: true, length: { maximum: 200 }
  validate :endpoint_belongs_to_a_push_service

  class << self
    # Only production has keys to sign with.
    def available?
      public_key.present? && keys[:private_key].present?
    end

    # Browsers refuse the padding WebPush.generate_key leaves at the end.
    def public_key = keys[:public_key]&.delete("=")
    def keys = Rails.configuration.x.web_push.presence || {}

    def digest(endpoint)
      Digest::SHA256.hexdigest(endpoint.to_s)
    end
  end

  def push(kind)
    WebPush.payload_send(message: message_for(kind).to_json, endpoint: endpoint, p256dh: p256dh_key, auth: auth_key,
      vapid: { subject: "https://#{AppConstants::CANONICAL_HOST}", **self.class.keys.slice(:public_key, :private_key) }, ttl: Reminder::WINDOW.to_i, **TIMEOUTS)
  rescue WebPush::ExpiredSubscription, WebPush::InvalidSubscription
    destroy if created_at.before?(SETTLING_IN.ago)
  rescue WebPush::ResponseError, SocketError, SystemCallError, Timeout::Error, OpenSSL::SSL::SSLError => error
    Rails.error.report(error, handled: true)
  end

  def message_for(kind)
    I18n.with_locale(user.locale || locale) do
      { title: I18n.t("reminders.#{kind}.push_title"), body: I18n.t("reminders.#{kind}.push_body"), tag: kind, path: "/headache_logs",
        icon: ActionController::Base.helpers.asset_path("favicon/android-chrome-192x192.png") }
    end
  end

  private
    def endpoint_belongs_to_a_push_service
      uri = URI.parse(endpoint.to_s)

      unless uri.is_a?(URI::HTTPS) && uri.port == 443 && SERVICES.any? { |service| uri.host == service || uri.host.to_s.end_with?(".#{service}") }
        errors.add(:endpoint, :invalid)
      end
    rescue URI::InvalidURIError
      errors.add(:endpoint, :invalid)
    end
end
