class AddUniqueIndexToResearchRecipients < ActiveRecord::Migration[8.1]
  def change
    add_index :research_recipients, [ :user_id, :research_id ], unique: true
  end
end
