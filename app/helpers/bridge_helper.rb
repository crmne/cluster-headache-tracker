module BridgeHelper
  def bridge_component_supported?(component)
    native_bridge_components.include?(component)
  end

  # Android 2.0 and 2.1 can show a form in a bottom sheet, depending on the path
  # configuration they last fetched, and crash when a page in it adds a toolbar button or
  # asks to confirm. They use the form's own submit button and the web view's confirm.
  def native_form_controls?
    !android_native_app_before_2_2?
  end

  # A new appearance makes Android rebuild the app's window. Versions 2.0 and 2.1 then
  # show Logs while the tab bar still highlights Account, so there they follow the phone.
  def appearance_choice?
    !android_native_app_before_2_2?
  end

  def bridge_body_attributes
    if hotwire_native_app?
      tag.attributes data: {
        controller: token_list("bridge--theme", "bridge--alert": native_form_controls?),
        bridge__theme_theme_value: current_appearance,
        bridge__alert_confirm_value: t("bridge.alert.confirm"),
        bridge__alert_destructive_confirm_value: t("bridge.alert.destructive_confirm"),
        bridge__alert_dismiss_value: t("bridge.alert.dismiss")
      }
    end
  end

  def flash_haptic_feedback(type)
    case type.to_s
    when "notice", "info" then "success"
    when "alert" then "warning"
    when "error" then "error"
    end
  end

  # Only on a calm visit: nothing just happened (no flash) and no other modal competes for attention.
  def show_review_prompt?
    bridge_component_supported?("review-prompt") && flash.empty? && !show_mobile_app_update_modal? &&
      current_user.welcome_seen_at? && ChangelogEntry.current.seen_by?(current_user) &&
      current_user.review_prompt_due?
  end

  private
    def android_native_app_before_2_2?
      android_native_app? && native_app_older_than?(2, 2, 0) && !native_app_older_than?(2, 0, 0)
    end

    def native_bridge_components
      @native_bridge_components ||= request.user_agent.to_s[/bridge-components: \[(.*?)\]/, 1].to_s.split
    end
end
