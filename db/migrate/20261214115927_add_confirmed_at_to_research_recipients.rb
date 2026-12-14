class AddConfirmedAtToResearchRecipients < ActiveRecord::Migration[8.1]
  def change
    add_column :research_recipients, :confirmed_at, :datetime
  end
end
