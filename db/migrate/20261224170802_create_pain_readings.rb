class CreatePainReadings < ActiveRecord::Migration[8.1]
  def change
    create_table :pain_readings do |t|
      t.references :headache_log, null: false, foreign_key: true
      t.integer :intensity, null: false
      t.datetime :recorded_at, null: false

      t.timestamps
    end
  end
end
