class CreateGroups < ActiveRecord::Migration[8.1]
  def change
    create_table :groups do |t|
      t.references :user, null: false, foreign_key: true, index: false
      t.string :name, null: false, limit: 20

      t.timestamps
    end

    add_index :groups, [ :user_id, :name ], unique: true
  end
end
