# How the pain went through one attack, as steps from one reading to the next,
# with what was taken along the way. Positions are minutes since the start.
class HeadacheLog::PainCurve
  Step = Data.define(:level, :from, :to)
  Mark = Data.define(:dose, :at)

  attr_reader :headache_log

  def initialize(headache_log)
    @headache_log = headache_log
    @readings = headache_log.pain_readings.to_a
  end

  # A single reading is the worst pain, which the page already says
  def any? = @readings.many? && length.positive?

  def length
    minutes_until(headache_log.end_time || @readings.last.recorded_at)
  end

  def steps
    @readings.each_with_index.map do |reading, index|
      following = @readings[index + 1]

      Step.new level: reading.intensity, from: minutes_until(reading.recorded_at), to: following ? minutes_until(following.recorded_at) : length
    end
  end

  def marks
    headache_log.medication_doses.map { |dose| Mark.new(dose: dose, at: minutes_until(dose.taken_at)) }.select { |mark| mark.at.between?(0, length) }
  end

  private
    def minutes_until(time)
      ((time - headache_log.start_time) / 1.minute).round.clamp(0..)
    end
end
