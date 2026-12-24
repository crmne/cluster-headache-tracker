# The help chat: a window from our own Chatwoot (support.plenty.is) that opens
# from the "?". It knows people only by User::SupportIdentity's code, signed so
# nobody can open somebody else's conversation, and it never learns a username.
#
# Its script runs in pages full of health data, so browsers only run the exact
# file named here. Chatwoot keeps the file's address across upgrades and
# changes what's in it, and from then on "?" opens the questions page instead,
# until the new file is checked and pinned (AGENTS.md, "Help chat").
class HelpChat
  class ScriptChanged < StandardError; end

  URL = "https://support.plenty.is"
  SCRIPT_INTEGRITY = "sha384-NMOiMrdTUxTmFY1l+sFGdJGBULpsENmHiq+1biXcN6oREUhlYB9ij9AFbm5/I3Xr"

  class << self
    # Only production has its own inbox. Elsewhere "?" opens the questions page.
    def available?
      website_token.present? && hmac_token.present?
    end

    def url = settings.fetch(:url, URL)
    def website_token = settings[:website_token]

    def signature_for(identifier)
      OpenSSL::HMAC.hexdigest("SHA256", hmac_token, identifier)
    end

    def check_script
      if available? && script_integrity != SCRIPT_INTEGRITY
        Sentry.capture_exception ScriptChanged.new("Chatwoot's script changed, so the help chat no longer opens")
      end
    end

    private
      def hmac_token = settings[:hmac_token]
      def settings = Rails.configuration.x.help_chat.presence || {}

      def script_integrity
        "sha384-#{Digest::SHA384.base64digest(Net::HTTP.get(URI("#{url}/packs/js/sdk.js")))}"
      end
  end
end
