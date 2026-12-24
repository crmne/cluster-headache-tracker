class CreateShadows < ActiveRecord::Migration[8.1]
  def change
    create_table :shadows do |t|
      t.references :user, null: false, foreign_key: true, index: false
      t.datetime :noticed_at, null: false

      t.timestamps
    end

    add_index :shadows, [ :user_id, :noticed_at ]
  end
end
