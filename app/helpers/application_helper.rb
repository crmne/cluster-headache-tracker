module ApplicationHelper
  def canonical_url
    "https://#{AppConstants::CANONICAL_HOST}#{request.path}"
  end

  def current_ai_visible_page
    @current_ai_visible_page ||= AiVisibleContent.page_for_path(request.path)
  end

  def app_title
    t("app.title")
  end

  def app_short_description
    t("app.short_description")
  end

  def app_description
    t("app.description")
  end

  def page_title
    if hotwire_native_app? && content_for(:title)
      # For native apps, only show the page title
      content_for(:title)
    elsif translated_public_page?
      translated_public_page_title
    elsif content_for(:title)
      [ content_for(:title), "Cluster Headache Tracker" ].uniq.join(" | ")
    elsif current_ai_visible_page && current_ai_visible_page[:path] != "/"
      [ current_ai_visible_page[:title], "Cluster Headache Tracker" ].uniq.join(" | ")
    else
      [ app_title, app_short_description ].compact.join(" | ")
    end
  end

  def page_meta_description
    if translated_public_page?
      translated_public_page_description
    elsif content_for?(:meta_description)
      content_for(:meta_description)
    elsif current_ai_visible_page
      current_ai_visible_page[:description]
    else
      app_description
    end
  end

  def page_robots_directive
    AiVisibleContent.robots_directive_for(request.path)
  end

  def page_og_type
    "website"
  end

  def ai_resource_link_tags
    links = [
      tag.link(rel: "alternate", type: "text/plain", title: "LLM-readable site summary", href: AiVisibleContent.absolute_url("/llms.txt")),
      tag.link(rel: "alternate", type: "text/plain", title: "Full LLM-readable site brief", href: AiVisibleContent.absolute_url("/llms-full.txt")),
      tag.link(rel: "alternate", type: "application/json", title: "Structured AI product profile", href: AiVisibleContent.absolute_url("/llm.json")),
      tag.link(rel: "alternate", type: "application/json", title: "AI entity map", href: AiVisibleContent.absolute_url("/entity-map.json"))
    ]

    if current_ai_visible_page
      links << tag.link(rel: "alternate", type: "text/markdown", title: "#{current_ai_visible_page[:title]} markdown", href: AiVisibleContent.absolute_url("/ai/page/#{current_ai_visible_page[:slug]}.md"))

      current_ai_visible_page[:topics].first(3).each do |topic|
        links << tag.link(rel: "alternate", type: "application/json", title: "#{topic} AI topic resource", href: AiVisibleContent.absolute_url("/ai/topic/#{AiVisibleContent.topic_slug(topic)}.json"))
      end
    end

    safe_join(links, "\n")
  end

  def ai_visible_json_ld_tag
    graph = AiVisibleContent.json_ld_for(
      path: request.path,
      logo_url: image_url("logo.png"),
      android_apk_url: android_apk_url,
      translation: (translated_public_page_metadata if translated_public_page?)
    )

    content_tag(:script, json_escape(JSON.pretty_generate(graph)).html_safe, type: "application/ld+json")
  end

  def faq_meta_description
    "Answers about using Cluster Headache Tracker, privacy, headache diary fields, doctor sharing, app access, and the limits of tracking versus medical advice."
  end

  def native_app_with_tabs?
    return false unless hotwire_native_app?

    version_parts = native_app_version_parts
    return false unless version_parts

    major, minor, build = version_parts

    # Return true for version 1.0.8+ or any version higher than 1.0.x
    return true if major > 1
    return true if major == 1 && minor > 0
    return true if major == 1 && minor == 0 && build >= 8

    false
  end

  # The apps' tabs since iOS 2.3 and Android 2.2: Medications, where earlier ones have Feedback
  def native_app_with_medications_tab?
    native_app_with_tabs? && !native_app_older_than?(2, ios_native_app? ? 3 : 2, 0)
  end

  def android_native_app?
    current_mobile_app_platform == "android"
  end

  def ios_native_app?
    current_mobile_app_platform == "ios"
  end

  def android_apk_url
    if snapshot = MobileReleaseSnapshot.find_by(platform: "android")
      snapshot.release_url.presence || AppConstants::ANDROID_APK_URL
    else
      AppConstants::ANDROID_APK_URL
    end
  end

  def current_mobile_app_platform
    return unless hotwire_native_app?

    request.headers["X-App-Platform"].presence&.downcase || platform_from_user_agent
  end

  def native_app_version
    request.headers["X-App-Version"].presence || version_from_user_agent
  end

  def native_app_older_than?(*version)
    (native_app_version_parts <=> version) == -1
  end

  def current_mobile_release_snapshot
    MobileReleaseSnapshot.find_by(platform: current_mobile_app_platform)
  end

  def current_mobile_app_platform_name
    if current_mobile_app_platform == "android"
      "Android"
    elsif current_mobile_app_platform == "ios"
      "iOS"
    end
  end

  def mobile_app_update_available?
    if snapshot = current_mobile_release_snapshot
      snapshot.update_available_for?(native_app_version)
    else
      false
    end
  end

  def mobile_app_update_required?
    if snapshot = current_mobile_release_snapshot
      snapshot.update_required_for?(native_app_version)
    else
      false
    end
  end

  # Unless the app can't go on without it, an update waits until an attack is over.
  def show_mobile_app_update_modal?
    if current_mobile_release_snapshot
      mobile_app_update_url.present? && (mobile_app_update_required? || mobile_app_update_offered?)
    else
      false
    end
  end

  def mobile_app_update_offered?
    mobile_app_update_available? && !mobile_app_from_store? && !current_user.current_attack
  end

  # The iOS app only comes from the App Store (or TestFlight) and the Android app says when Google
  # Play installed it (`store=play`). Stores update their apps themselves and forbid pointing at
  # downloads elsewhere, so these builds only hear about updates they must install, from their store.
  def mobile_app_from_store?
    ios_native_app? || native_app_store == "play"
  end

  def mobile_app_update_url
    if ios_native_app?
      AppConstants::IOS_APP_STORE_URL.presence
    elsif mobile_app_from_store?
      AppConstants::PLAY_STORE_URL
    else
      current_mobile_release_snapshot&.release_url
    end
  end

  # Before 2.2 the Android app had another package name, so Android takes a newer one for another app.
  def mobile_app_update_installs_beside?
    android_native_app? && native_app_older_than?(2, 2, 0)
  end

  # The App Store and Google Play only let an app take donations through their own
  # in-app purchases, so their builds don't show the link to GitHub Sponsors.
  def sponsor_links?
    !mobile_app_from_store?
  end

  def native_app_store
    request.user_agent.to_s[/ClusterHeadacheTracker;[^\[]*?\bstore=([\w-]+)/, 1] if hotwire_native_app?
  end

  private
    def platform_from_user_agent
      user_agent = request.user_agent.to_s

      if user_agent.include?("Android")
        "android"
      elsif user_agent.include?("iPhone") || user_agent.include?("iPad") || user_agent.include?("iOS")
        "ios"
      end
    end

    def version_from_user_agent
      user_agent = request.user_agent.to_s

      if match = user_agent.match(/ClusterHeadacheTracker;\s*platform=\w+;\s*version=([0-9.]+);\s*build=[^;]+;?/)
        match[1]
      elsif match = user_agent.match(/ClusterHeadacheTracker\/([0-9]+\.[0-9]+\.[0-9]+)(?:\.[0-9]+)?;/)
        match[1]
      end
    end

    def native_app_version_parts
      return nil unless hotwire_native_app?

      if version = native_app_version
        version.split(".").map(&:to_i)
      end
    end
end
