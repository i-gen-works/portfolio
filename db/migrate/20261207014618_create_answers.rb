class CreateAnswers < ActiveRecord::Migration[8.1]
  def change
    create_table :answers do |t|
      t.references :research_recipient, null: false, foreign_key: true
      t.text :content, null: false

      t.timestamps
    end
  end
end
