class ChangelogEntry
  Point = Data.define(:title, :body, :icon, :website_only)

  attr_reader :key, :points, :share_url, :support_url

  def self.current
    find(AppConstants::CHANGELOG_KEY)
  end

  def self.find(key)
    new(key:, attributes: entries.fetch(key))
  end

  def initialize(key:, attributes:)
    @key = key
    @points = attributes.fetch("points").map { |point| build_point(**point.symbolize_keys) }
    @share_url = attributes.fetch("share_url")
    @support_url = attributes.fetch("support_url")
  end

  def title
    text "title"
  end

  def introduction
    text "introduction"
  end

  def share_text
    text "share_text"
  end

  def seen_by?(user)
    user.last_seen_changelog == key
  end

  private
    def build_point(name:, icon:, website_only: false)
      Point.new(title: text("points.#{name}.title"), body: text("points.#{name}.body"), icon:, website_only:)
    end

    def text(name)
      I18n.t(name, scope: [ :changelog_entries, key ])
    end

  class << self
    private
      def entries
        @entries ||= YAML.safe_load(Rails.root.join("config/changelog_entries.yml").read).fetch("entries")
      end
  end
end
