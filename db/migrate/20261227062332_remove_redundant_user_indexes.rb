class RemoveRedundantUserIndexes < ActiveRecord::Migration[8.1]
  def change
    remove_index :favorites, :user_id
    remove_index :research_recipients, :user_id
  end
end
