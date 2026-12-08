class CreateResearchRecipients < ActiveRecord::Migration[8.1]
  def change
    create_table :research_recipients do |t|
      t.references :user, null: false
      t.references :research, null: false
      t.integer :rr_status, null: false, default: 0
      t.timestamps
    end
  end
end
