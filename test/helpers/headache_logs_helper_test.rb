require "test_helper"

class HeadacheLogsHelperTest < ActionView::TestCase
  test "durations read naturally" do
    assert_equal [ "0 min", "47 min", "1 h", "1 h 16 min" ], [ 0, 47, 60, 76 ].map { |minutes| duration_label(minutes) }
  end

  test "weeks are named in each language" do
    travel_to Time.utc(2026, 12, 24, 12, 0) do
      labels = %i[ en de es it ].map { |locale| I18n.with_locale(locale) { week_label(Date.new(2026, 11, 30)) } }

      assert_equal [ "November 30 to December 6", "30. November bis 6. Dezember", "30 de noviembre al 6 de diciembre", "Dal 30 novembre al 6 dicembre" ], labels
      assert_equal "December 1 to 7, 2025", week_label(Date.new(2025, 12, 1))
    end
  end
end
