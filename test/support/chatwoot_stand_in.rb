# Chatwoot for system tests: its real script, as recorded when it was pinned
# (HelpChat::SCRIPT_INTEGRITY), and a page standing in for its chat window.
class ChatwootStandIn
  FILES = Rails.root.join("test/fixtures/files/chatwoot")
  WINDOW = <<~HTML
    <!doctype html><title>Chat</title><body>Chat window</body>
    <script>
      const tell = (event, data = {}) => parent.postMessage("chatwoot-widget:" + JSON.stringify({ event, ...data }), "*")
      addEventListener("message", ({ data }) => {
        if (String(data).includes('"set-user"')) document.body.append(" for " + JSON.parse(data.replace("chatwoot-widget:", "")).identifier)
        if (data === "answer") tell("handleNotificationDot", { unreadMessageCount: 1 })
      })
      tell("loaded", { config: { authToken: "stand-in", channelConfig: { widgetColor: "#4f46e5" } } })
    </script>
  HTML

  def initialize(app)
    @app = app
  end

  def call(env)
    case env["PATH_INFO"]
    when "/packs/js/sdk.js" then respond "text/javascript", FILES.join("sdk.js").read
    when "/audio/widget/ding.mp3" then respond "audio/mpeg", FILES.join("ding.mp3").binread
    when "/widget" then respond "text/html", WINDOW
    else @app.call(env)
    end
  end

  private
    def respond(type, body)
      [ 200, { "content-type" => type, "cache-control" => "no-store" }, [ body ] ]
    end
end
