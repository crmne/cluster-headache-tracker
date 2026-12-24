module HelpChatHelper
  # Opens the help chat, or the questions page where there's no chat
  def help_link(**options, &block)
    link_to faq_path(locale: nil), data: (help_chat_data if HelpChat.available?), **options, &block
  end

  private
    def help_chat_data
      { controller: "help-chat", action: "help-chat#toggle",
        help_chat_url_value: HelpChat.url, help_chat_token_value: HelpChat.website_token,
        help_chat_integrity_value: HelpChat::SCRIPT_INTEGRITY, help_chat_locale_value: I18n.locale }.merge(help_chat_person)
    end

    def help_chat_person
      if user_signed_in?
        identifier = current_user.support_identifier

        { help_chat_identifier_value: identifier,
          help_chat_person_value: {
            name: "Tracker user #{identifier.first(6).upcase}",
            identifier_hash: HelpChat.signature_for(identifier),
            custom_attributes: { app: help_chat_app, language: I18n.locale }
          } }
      else
        {}
      end
    end

    def help_chat_app
      hotwire_native_app? ? [ current_mobile_app_platform_name, native_app_version ].compact.join(" ") : "Web"
    end
end
