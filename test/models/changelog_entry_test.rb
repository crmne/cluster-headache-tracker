require "test_helper"

class ChangelogEntryTest < ActiveSupport::TestCase
  test "someone who saw an earlier entry hasn't seen the current one" do
    assert_not ChangelogEntry.current.seen_by?(User.new(last_seen_changelog: "2026-04-fresh-look"))
    assert ChangelogEntry.current.seen_by?(User.new(last_seen_changelog: AppConstants::CHANGELOG_KEY))
  end

  test "the current entry is written in every language" do
    I18n.available_locales.each do |locale|
      I18n.with_locale(locale) do
        entry = ChangelogEntry.current
        texts = [ entry.title, entry.introduction, entry.share_text ] + entry.points.flat_map { |point| [ point.title, point.body ] }

        assert_empty texts.grep(/translation missing/i), locale
      end
    end
  end
end
