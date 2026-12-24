# How bad the pain was at one moment of an attack
class PainReading < ApplicationRecord
  belongs_to :headache_log, inverse_of: :pain_readings

  attribute :recorded_at, default: -> { Current.wall_clock_now }

  validates :recorded_at, presence: true
  validates :intensity, numericality: { only_integer: true, in: 1..10 }

  scope :chronological, -> { order(:recorded_at, :id) }
end
