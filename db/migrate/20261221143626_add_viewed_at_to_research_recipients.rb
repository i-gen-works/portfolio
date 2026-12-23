class AddViewedAtToResearchRecipients < ActiveRecord::Migration[8.1]
  def change
    add_column :research_recipients, :viewed_at, :datetime

    add_index :research_recipients,
              [ :user_id, :viewed_at ]
  end
end
