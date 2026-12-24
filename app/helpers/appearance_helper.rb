module AppearanceHelper
  THEME_COLORS = { "light" => "#ffffff", "dark" => "#111827" }.freeze

  # "light" or "dark" when someone picked one, nil to follow their device
  def current_appearance
    current_user&.appearance_in_database
  end

  # The color browsers give their own bars
  def theme_color_tags
    if current_appearance
      tag.meta name: "theme-color", content: THEME_COLORS.fetch(current_appearance)
    else
      safe_join(THEME_COLORS.map { |appearance, color| tag.meta(name: "theme-color", content: color, media: "(prefers-color-scheme: #{appearance})") }, "\n")
    end
  end
end
