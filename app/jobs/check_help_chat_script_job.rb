class CheckHelpChatScriptJob < ApplicationJob
  queue_as :default

  def perform
    HelpChat.check_script
  end
end
