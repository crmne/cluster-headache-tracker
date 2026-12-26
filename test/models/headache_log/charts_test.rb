require "test_helper"

class HeadacheLog::ChartsTest < ActiveSupport::TestCase
  test "counts attacks each week, empty ones included" do
    charts = charts_for "2026-03-02 01:00", "2026-03-04 01:00", "2026-03-17 01:00", to: "2026-03-20"

    assert_predicate charts, :weekly?
    assert_equal [ 2, 0, 1 ], charts.by_period.map(&:count)
    assert_equal Date.new(2026, 3, 2), charts.by_period.first.start_on
  end

  test "counts attacks each month over longer periods" do
    charts = charts_for "2025-11-30 01:00", "2026-01-10 01:00", from: "2025-11-15", to: "2026-06-10"

    assert_not charts.weekly?
    assert_equal [ 1, 0, 1, 0, 0, 0, 0, 0 ], charts.by_period.map(&:count)
  end

  test "keeps the night in one piece, from noon to noon" do
    charts = charts_for "2026-03-01 23:30", "2026-03-02 01:10", "2026-03-03 02:00", "2026-03-04 13:00", to: "2026-03-04"

    hours = charts.by_time_of_day(2)
    assert_equal 12, hours.size
    assert_equal [ 12, 1 ], [ hours.first.start_hour, hours.first.count ]
    assert_equal({ 22 => 1, 0 => 1, 2 => 1 }, hours.drop(1).select { |bar| bar.count.positive? }.to_h { |bar| [ bar.start_hour, bar.count ] })
    assert_equal [ 1, 3 ], [ charts.by_time_of_day(4).first.count, charts.by_time_of_day(4).drop(1).sum(&:count) ]
  end

  test "names the busiest hours once half of at least five attacks started in them" do
    nightly = [ "2026-03-01 01:10", "2026-03-02 02:00", "2026-03-03 04:59" ]

    assert_nil charts_for(*nightly).busiest_hours
    assert_equal [ 1, 5, 3 ], charts_for(*nightly, "2026-03-04 13:00", "2026-03-05 19:00").busiest_hours.then { |hours| [ hours.start_hour, hours.end_hour, hours.count ] }
    assert_nil charts_for("2026-03-01 00:00", "2026-03-01 05:00", "2026-03-01 10:00", "2026-03-01 15:00", "2026-03-01 20:00").busiest_hours
  end

  test "groups attacks by how long they lasted, leaving out open ones" do
    logs = [ 29, 30, 60, 89, 90, nil ].map { |minutes| attack("2026-03-01 01:00", minutes: minutes) }
    charts = HeadacheLog::Charts.new(logs)

    assert_equal({ under_30: 1, under_60: 1, under_90: 2, over_90: 1 }, charts.by_length)
    assert_equal 60, charts.average_length
    assert_nil HeadacheLog::Charts.new([ attack("2026-03-01 01:00", minutes: nil) ]).by_length
  end

  test "sums up the period" do
    logs = [ attack("2026-03-01 01:00", intensity: 6), attack("2026-03-01 20:00", intensity: 9), attack("2026-03-03 01:00", intensity: 10) ]
    charts = HeadacheLog::Charts.new(logs, to: Date.new(2026, 3, 10))

    assert_equal [ 3, 2, 10, 8.3 ], [ charts.attacks, charts.attack_days, charts.days, charts.average_pain ]
  end

  test "counts triggers however they were written, most frequent first" do
    logs = [ "alcohol, stress", "Stress", "stress, Stress", nil ].map { |triggers| attack("2026-03-01 01:00", triggers: triggers) }

    assert_equal({ "Stress" => 3, "Alcohol" => 1 }, HeadacheLog::Charts.new(logs).triggers.to_h { |trigger| [ trigger.name, trigger.count ] })
  end

  test "groups readings of air pressure and keeps the gaps" do
    logs = [ 1001.4, 1004.9, 1012.0, nil ].map { |pressure| attack("2026-03-01 01:00", barometric_pressure: pressure) }

    assert_equal({ 1000 => 2, 1005 => 0, 1010 => 1 }, HeadacheLog::Charts.new(logs).by_pressure)
    assert_nil HeadacheLog::Charts.new([ attack("2026-03-01 01:00") ]).by_pressure
  end

  test "counts the sides that were noted, most frequent first" do
    logs = [ "left", "right", "right", nil ].map { |side| attack("2026-03-01 01:00", side: side) }

    assert_equal [ [ "right", 2 ], [ "left", 1 ] ], HeadacheLog::Charts.new(logs).sides.to_a
    assert_empty HeadacheLog::Charts.new([ attack("2026-03-01 01:00") ]).sides
  end

  test "has nothing to draw without attacks" do
    assert_not HeadacheLog::Charts.new([]).any?
  end

  private
    def charts_for(*starts, from: nil, to: "2026-03-31")
      HeadacheLog::Charts.new(starts.map { |start| attack(start) }, from: from&.to_date, to: to.to_date)
    end

    def attack(start, minutes: 45, intensity: 7, **attributes)
      start_time = Time.zone.parse(start)

      HeadacheLog.new(start_time: start_time, end_time: (start_time + minutes.minutes if minutes), intensity: intensity, **attributes)
    end
end
