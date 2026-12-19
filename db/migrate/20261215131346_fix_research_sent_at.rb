class FixResearchSentAt < ActiveRecord::Migration[8.1]
  def change
    drop_table :add_sent_at_to_researches do |t|
      t.datetime :sent_at
      t.timestamps
    end

    add_column :researches, :sent_at, :datetime
  end
end
