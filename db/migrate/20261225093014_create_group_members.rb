class CreateGroupMembers < ActiveRecord::Migration[8.1]
  def change
    create_table :group_members do |t|
      t.references :group, null: false, foreign_key: true, index: false
      t.references :user_contact, null: false, foreign_key: true

      t.timestamps
    end

    add_index :group_members, [ :group_id, :user_contact_id ], unique: true
  end
end
