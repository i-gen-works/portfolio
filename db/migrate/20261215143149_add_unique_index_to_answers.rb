class AddUniqueIndexToAnswers < ActiveRecord::Migration[8.1]
  def change
    remove_index :answers, :research_recipient_id
    add_index :answers, :research_recipient_id, unique: true
  end
end
