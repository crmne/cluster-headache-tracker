require "csv"

class HeadacheLog < ApplicationRecord
  include Endable
  include Medicated
  include PainTracked
  include Photographed

  CSV_HEADERS = %w[ start_time end_time intensity medication triggers notes barometric_pressure side ].freeze
  SIDES = %w[ left right both ].freeze
  BAROMETRIC_PRESSURE_RANGE = 870..1085
  PRESSURE_BAND_WIDTH = 5

  belongs_to :user, counter_cache: true

  validates :start_time, :intensity, presence: true
  validates :intensity, numericality: { greater_than_or_equal_to: 1, less_than_or_equal_to: 10 }
  validates :side, inclusion: { in: SIDES }, allow_nil: true
  validates :barometric_pressure, numericality: { in: BAROMETRIC_PRESSURE_RANGE }, allow_nil: true

  # What people write about an attack is health data, encrypted at rest, so
  # the database never filters or sorts by it: filters match in Ruby.
  encrypts :medication, :triggers, :notes, :side

  normalizes :medication, with: ->(value) { value.downcase.split(",").map(&:strip).reject(&:blank?).join(", ") }
  normalizes :triggers, with: ->(value) { value.split(",").map(&:strip).reject(&:blank?).join(", ") }
  normalizes :side, with: ->(value) { value.strip.downcase.presence }

  after_commit :broadcast_changes

  scope :chronological, -> { order(:start_time) }
  scope :recent_first, -> { order(start_time: :desc) }
  scope :today, -> { where(start_time: Time.current.all_day) }
  scope :started_after, ->(date) { where("start_time >= ?", date.beginning_of_day) }
  scope :ended_before, ->(date) { where("end_time <= ? OR end_time IS NULL", date.end_of_day) }
  scope :with_triggers, ->(text) { matching { |log| log.triggers.to_s.downcase.include?(text.downcase) } }

  class << self
    def filtered_by(params)
      headache_logs = all

      if start_date = filter_date(params[:start_time])
        headache_logs = headache_logs.started_after(start_date)
      end

      if end_date = filter_date(params[:end_time])
        headache_logs = headache_logs.ended_before(end_date)
      end

      if params[:triggers].present?
        headache_logs = headache_logs.with_triggers(params[:triggers])
      end

      if params[:medication].present?
        headache_logs = headache_logs.with_medication(params[:medication])
      end

      headache_logs
    end

    # Filters come from the URL, so one that isn't a date filters nothing.
    def filter_date(value)
      Date.parse(value.to_s) if value.present?
    rescue ArgumentError
      nil
    end

    # Narrows to the logs the block picks, checked in Ruby since the columns
    # they're picked by are encrypted. Stays a relation, so it chains.
    def matching(&block)
      where(id: select(&block).map(&:id))
    end

    def cycles(today: Current.today)
      Cycles.new(all, today: today)
    end

    def charts(filters = {})
      Charts.new preload(medication_doses: :medication), from: filter_date(filters[:start_time]), to: filter_date(filters[:end_time])
    end

    def report(**options)
      Report.new(all, **options)
    end

    def to_csv
      CSV.generate(headers: true) do |csv|
        csv << CSV_HEADERS

        recent_first.includes(medication_doses: :medication).each do |log|
          csv << [
            log.start_time.strftime("%Y-%m-%d %H:%M:%S"),
            log.end_time&.strftime("%Y-%m-%d %H:%M:%S"),
            log.intensity.to_s,
            log.medication_text,
            log.triggers.to_s,
            log.notes.to_s,
            log.barometric_pressure&.to_s("F"),
            log.side
          ]
        end
      end
    end

    def import_csv(file:, user:)
      contents = File.read(file.path, encoding: "bom|utf-8")

      if migraine_buddy_export = MigraineBuddyExport.parse(contents)
        import_logs migraine_buddy_export.log_attributes, format: :migraine_buddy, user: user
      else
        import_logs native_log_attributes_from(contents), format: :cluster_headache_tracker, user: user
      end
    end

    def sample_logs
      base_date = Date.current - 18.days
      medications = { oxygen: { color: Medication::OXYGEN_COLOR }, sumatriptan: { color: "#f59e0b" } }.to_h do |name, attributes|
        [ name, Medication.new(name: I18n.t("headache_log_samples.medications.#{name}"), kind: name == :oxygen ? :oxygen : :abortive, **attributes) ]
      end
      oxygen = ->(minutes, relief:) { { medication: medications[:oxygen], amount: 15, unit: Medication::OXYGEN_UNIT, duration_minutes: minutes, minutes_to_relief: relief } }
      sumatriptan = ->(relief) { { medication: medications[:sumatriptan], amount: 6, unit: "mg", minutes_to_relief: relief } }
      sleep_disruption = I18n.t("headache_log_samples.triggers.sleep_disruption")

      [
        sample_log(base_date, "02:10", "02:55", 8, oxygen.(15, relief: 14), sleep_disruption, I18n.t("headache_log_samples.notes.right_eye_pain")),
        sample_log(base_date + 1.day, "01:42", "02:34", 9, oxygen.(20, relief: 18), sleep_disruption, I18n.t("headache_log_samples.notes.woke_tearing_restless")),
        sample_log(base_date + 3.days, "22:18", "22:56", 7, sumatriptan.(12), I18n.t("headache_log_samples.triggers.alcohol"), I18n.t("headache_log_samples.notes.after_alcohol")),
        sample_log(base_date + 5.days, "03:05", "04:12", 10, oxygen.(25, relief: 25), sleep_disruption, I18n.t("headache_log_samples.notes.severe_slower_relief")),
        sample_log(base_date + 6.days, "13:24", "13:58", 6, oxygen.(12, relief: 11), nil, I18n.t("headache_log_samples.notes.shorter_daytime")),
        sample_log(base_date + 8.days, "00:38", "01:29", 8, oxygen.(18, relief: 16), sleep_disruption, I18n.t("headache_log_samples.notes.woke_nasal_congestion")),
        sample_log(base_date + 10.days, "02:48", "03:31", 9, oxygen.(20, relief: 18), sleep_disruption, I18n.t("headache_log_samples.notes.pacing_tearing")),
        sample_log(base_date + 12.days, "21:16", "22:04", 7, sumatriptan.(15), I18n.t("headache_log_samples.triggers.weather_change"), I18n.t("headache_log_samples.notes.evening_within_hour")),
        sample_log(base_date + 13.days, "04:12", "04:49", 8, oxygen.(15, relief: 14), sleep_disruption, I18n.t("headache_log_samples.notes.mild_shadow")),
        sample_log(base_date + 15.days, "01:08", "02:02", 9, oxygen.(20, relief: 18), sleep_disruption, I18n.t("headache_log_samples.notes.typical_overnight"))
      ].tap do |logs|
        # The marketing sample report shows these unsaved logs like a real
        # report, so quack like a relation.
        def logs.charts = HeadacheLog::Charts.new(self)
        def logs.cycles = HeadacheLog::Cycles.new(self)
      end
    end

    private
      def import_logs(logs_attributes, format:, user:)
        ImportResult.new(format: format).tap do |result|
          logs_attributes.each do |attributes|
            result.record import_log(attributes, user)
          end
        end
      end

      def import_log(attributes, user)
        if attributes.nil?
          :invalid
        elsif user.headache_logs.exists?(start_time: attributes[:start_time])
          :duplicate
        elsif import_with_medication_doses(attributes, user)
          :imported
        else
          :invalid
        end
      end

      # Imported medication text becomes MedicationDose records, like logs logged in the app.
      def import_with_medication_doses(attributes, user)
        user.headache_logs.new(attributes).tap { |log| log.take_medication_from(attributes[:medication]) }.save
      end

      def import_attributes_from(row)
        {
          start_time: parse_time(row[:start_time]),
          end_time: parse_time(row[:end_time]),
          intensity: row[:intensity],
          medication: row[:medication],
          triggers: row[:triggers],
          notes: row[:notes],
          barometric_pressure: row[:barometric_pressure],
          side: (row[:side] if SIDES.include?(row[:side].to_s.strip.downcase))
        }
      end

      def native_log_attributes_from(contents)
        CSV.parse(contents, headers: true, header_converters: :symbol).map do |row|
          import_attributes_from(row)
        rescue ArgumentError
          nil
        end
      end

      def parse_time(time_string)
        if time_string.present?
          Time.zone.parse(time_string)
        end
      end

      def sample_log(date, start_time, end_time, intensity, dose, triggers, notes)
        starts_at = Time.zone.parse("#{date} #{start_time}")

        new(start_time: starts_at, end_time: Time.zone.parse("#{date} #{end_time}"), intensity: intensity, side: "right", triggers: triggers, notes: notes).tap do |log|
          log.medication_doses.build(taken_at: starts_at + 4.minutes, effectiveness: :helped, **dose)
        end
      end
  end

  def duration
    if end_time
      end_time - start_time
    end
  end

  def medication_list = medication.to_s.split(",").map(&:strip)
  def trigger_list = triggers.to_s.split(",").map(&:strip)

  def trigger_list=(names)
    self.triggers = Array(names).join(",")
  end

  private
    # Logs and Charts are fetched again by the pages showing them, which keeps
    # their filters, language and time zone.
    def broadcast_changes
      broadcast_refresh_to [ user, "headache_logs" ]
      broadcast_update_ongoing_headaches
    end

    def broadcast_update_ongoing_headaches
      # Every signed-in page listens to this stream (the application layout)
      Turbo::StreamsChannel.broadcast_replace_to [ user, "application" ], target: "ongoing_headaches",
                                                                          partial: "headache_logs/ongoing_headaches",
                                                                          locals: { current_user: user }
    end
end
