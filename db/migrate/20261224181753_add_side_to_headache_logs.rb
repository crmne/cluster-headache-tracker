class AddSideToHeadacheLogs < ActiveRecord::Migration[8.1]
  def change
    add_column :headache_logs, :side, :text
  end
end
