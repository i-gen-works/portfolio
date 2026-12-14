class AddConfirmedAtToAnswers < ActiveRecord::Migration[8.1]
  def change
    add_column :answers, :confirmed_at, :datetime
  end
end
