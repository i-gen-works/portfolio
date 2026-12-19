class AddForeignKeysToResearchRecipients < ActiveRecord::Migration[8.1]
  def change
    add_foreign_key :research_recipients, :users
    add_foreign_key :research_recipients, :researches
  end
end
