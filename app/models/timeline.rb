# Attacks, shadows and the doses taken outside attacks, newest first and grouped by
# day. Doses taken during an attack are shown inside it. Days without either
# are there too, run together, so a quiet stretch reads as one. Paginated with
# a time cursor so it stays fast however long someone has been tracking.
class Timeline
  PAGE_SIZE = 40

  Day = Data.define(:date, :entries) do
    def attacks = entries.grep(HeadacheLog)
    def doses = entries.grep(MedicationDose)
  end

  QuietDays = Data.define(:from, :to)

  attr_reader :user, :before, :limit

  def initialize(user, before: nil, limit: PAGE_SIZE)
    @user = user
    @before = Time.zone.parse(before.to_s) if before.present?
    @limit = limit
  end

  # Days with something in them, and the quiet ones in between
  def stretches
    [ *([ Day.new(date: Current.today, entries: []) ] if starts_with_today?), *days ].each_with_object([]) do |day, stretches|
      if stretches.any? && (gap = day.date.tomorrow..stretches.last.date.yesterday).any?
        stretches << QuietDays.new(from: gap.first, to: gap.last)
      end

      stretches << day
    end
  end

  def days
    @days ||= entries.group_by { |entry| time_of(entry).to_date }.map { |date, entries| Day.new(date: date, entries: entries) }
  end

  def entries
    @entries ||= (headache_logs + standalone_doses + shadows).sort_by { |entry| time_of(entry) }.reverse.first(limit)
  end

  def next_before
    if entries.size == limit
      time_of(entries.last).iso8601(6)
    end
  end

  private
    def starts_with_today?
      before.nil? && days.any? && days.first.date < Current.today
    end

    def headache_logs
      page(user.headache_logs.includes(medication_doses: :medication), :start_time)
    end

    def standalone_doses
      page(user.medication_doses.standalone.includes(:medication), :taken_at)
    end

    def shadows
      page(user.shadows, :noticed_at)
    end

    def page(scope, column)
      scope = scope.where(column => ...before) if before
      scope.order(column => :desc).limit(limit).to_a
    end

    def time_of(entry)
      case entry
      when HeadacheLog then entry.start_time
      when MedicationDose then entry.taken_at
      when Shadow then entry.noticed_at
      end
    end
end
