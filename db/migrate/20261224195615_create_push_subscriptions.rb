class CreatePushSubscriptions < ActiveRecord::Migration[8.1]
  def change
    create_table :push_subscriptions do |t|
      t.references :user, null: false, foreign_key: true
      t.text :endpoint, null: false
      t.string :endpoint_digest, null: false, index: { unique: true }
      t.string :p256dh_key, null: false
      t.string :auth_key, null: false
      t.string :locale, null: false

      t.timestamps
    end
  end
end
