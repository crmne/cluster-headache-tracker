class AddAppearanceToUsers < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :appearance, :string
  end
end
