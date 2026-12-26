# The pain as it goes up and down during an attack. The log's own intensity
# stays the worst of it, which is what lists, charts and reports show.
module HeadacheLog::PainTracked
  extend ActiveSupport::Concern

  included do
    has_many :pain_readings, -> { chronological }, dependent: :delete_all, inverse_of: :headache_log
  end

  def current_pain
    pain_readings.last&.intensity || intensity
  end

  def record_pain(level)
    pain_readings.build(intensity: level)
    self.intensity = [ intensity, level.to_i ].max
    save
  end
end
