require "test_helper"

class Medication::DoseHistoryTest < ActiveSupport::TestCase
  test "says from when to when each dose was taken" do
    history = history_of [ "2026-12-01", 240 ], [ "2026-12-02", 240 ], [ "2026-12-14", 360 ], [ "2026-12-15", 360 ]

    assert_predicate history, :changed?
    assert_equal [ [ "240 mg", Date.new(2026, 12, 1), Date.new(2026, 12, 2) ], [ "360 mg", Date.new(2026, 12, 14), Date.new(2026, 12, 15) ] ],
      history.stretches.map { |stretch| [ stretch.amount, stretch.from, stretch.to ] }
  end

  test "hasn't changed with a single dose, or none written down" do
    assert_not history_of([ "2026-12-01", 240 ], [ "2026-12-02", 240 ]).changed?
    assert_not history_of([ "2026-12-01", nil ]).changed?
  end

  private
    def history_of(*doses)
      medication = Medication.new(name: "Verapamil", unit: "mg")

      Medication::DoseHistory.new(doses.map { |day, amount| MedicationDose.new(medication: medication, taken_at: Time.zone.parse("#{day} 08:00"), amount: amount, unit: "mg") })
    end
end
