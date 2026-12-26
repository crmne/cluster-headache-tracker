# How much of a medication was taken over time, as stretches of the same dose:
# 240 mg from December 1 to 13, then 360 mg.
class Medication::DoseHistory
  Stretch = Data.define(:amount, :from, :to)

  def initialize(doses)
    @doses = doses.select(&:amount_label).sort_by(&:taken_at)
  end

  def changed? = stretches.many?

  def stretches
    @stretches ||= @doses.slice_when { |dose, following| dose.amount_label != following.amount_label }.map do |doses|
      Stretch.new(amount: doses.first.amount_label, from: doses.first.taken_at.to_date, to: doses.last.taken_at.to_date)
    end
  end
end
