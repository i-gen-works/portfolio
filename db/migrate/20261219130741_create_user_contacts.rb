class CreateUserContacts < ActiveRecord::Migration[8.1]
  def change
    create_table :user_contacts do |t|
      t.references :user, null: false, foreign_key: true, index: false
      t.references :contact, null: false, foreign_key: true

      t.timestamps
    end

    add_index :user_contacts, [ :user_id, :contact_id ], unique: true
  end
end
