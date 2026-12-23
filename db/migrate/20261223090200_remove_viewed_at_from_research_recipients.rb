class RemoveViewedAtFromResearchRecipients < ActiveRecord::Migration[8.1]
  def change
    remove_column :research_recipients, :viewed_at, :datetime
  end
end
