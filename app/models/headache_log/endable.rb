# Attacks end when someone says so, and many forget. One open for longer than
# any attack lasts (ICHD-3 gives cluster attacks up to three hours) is taken as
# forgotten: we ask when it ended, and it doesn't keep the next from starting.
module HeadacheLog::Endable
  extend ActiveSupport::Concern

  FORGOTTEN_AFTER = 6.hours
  USUAL_DURATIONS = [ 30, 60, 90, 120, 180 ].freeze # minutes

  included do
    scope :ongoing, -> { where(end_time: nil) }
    scope :forgotten, -> { ongoing.where(start_time: ...forgotten_before) }
    scope :in_progress, -> { ongoing.where(start_time: forgotten_before..) }
  end

  class_methods do
    def forgotten_before
      Current.wall_clock_now - FORGOTTEN_AFTER
    end
  end

  def ongoing?
    end_time.nil?
  end

  def forgotten?
    ongoing? && start_time < self.class.forgotten_before
  end

  def duration_in_minutes
    ((end_time - start_time) / 1.minute).round if end_time
  end

  def end_after(minutes)
    if USUAL_DURATIONS.include?(minutes)
      update(end_time: start_time + minutes.minutes)
    end
  end
end
