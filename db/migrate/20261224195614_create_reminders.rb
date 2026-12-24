class CreateReminders < ActiveRecord::Migration[8.1]
  def change
    create_table :reminders do |t|
      t.references :user, null: false, foreign_key: true, index: false
      t.string :kind, null: false
      t.string :time_of_day, null: false
      t.date :last_sent_on

      t.timestamps

      t.index %i[ user_id kind ], unique: true
    end
  end
end
