class RemoveObsoleteViewedAtIndexFromResearchRecipients < ActiveRecord::Migration[8.1]
  def change
    remove_index :research_recipients,
                 :user_id,
                 name: "index_research_recipients_on_user_id_and_viewed_at"
  end
end
