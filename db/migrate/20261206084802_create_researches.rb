class CreateResearches < ActiveRecord::Migration[8.1]
  def change
    create_table :researches do |t|
      t.references :user, null: false, foreign_key: true
      t.string :title, null: false
      t.text :body, null: false
      t.datetime :deadline, null: false
      t.integer :r_status, null: false, default: 0

      t.timestamps
    end
  end
end
