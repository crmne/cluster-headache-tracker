require "csv"

# Mild pain in the usual place that never becomes an attack. It's noted on its
# own, so it never counts in anything about attacks: not in averages, charts,
# cycles, the days without attacks or the apps' widgets.
class Shadow < ApplicationRecord
  CSV_HEADERS = %w[ noticed_at ].freeze

  belongs_to :user

  attribute :noticed_at, default: -> { Current.wall_clock_now }

  validates :noticed_at, presence: true

  scope :recent_first, -> { order(noticed_at: :desc) }
  scope :noticed_between, ->(from, to) { where(noticed_at: from&.beginning_of_day..to&.end_of_day) }

  after_commit -> { broadcast_refresh_to [ user, "headache_logs" ] }

  class << self
    # The dates people filter their attacks by. Triggers and medications are only noted for attacks.
    def filtered_by(params)
      if params[:triggers].present? || params[:medication].present?
        none
      else
        noticed_between HeadacheLog.filter_date(params[:start_time]), HeadacheLog.filter_date(params[:end_time])
      end
    end

    def to_csv
      CSV.generate do |csv|
        csv << CSV_HEADERS
        recent_first.each { |shadow| csv << [ shadow.noticed_at.strftime("%Y-%m-%d %H:%M:%S") ] }
      end
    end
  end
end
