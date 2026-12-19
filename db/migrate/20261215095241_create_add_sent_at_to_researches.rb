class CreateAddSentAtToResearches < ActiveRecord::Migration[8.1]
  def change
    create_table :add_sent_at_to_researches do |t|
      t.datetime :sent_at

      t.timestamps
    end
  end
end
