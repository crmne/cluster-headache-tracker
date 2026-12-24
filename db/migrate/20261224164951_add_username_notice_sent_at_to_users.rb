class AddUsernameNoticeSentAtToUsers < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :username_notice_sent_at, :datetime
  end
end
