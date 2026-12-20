class FixContactForeignKeyOnUserContacts < ActiveRecord::Migration[8.1]
  def change
    remove_foreign_key :user_contacts, :contacts, column: :contact_id

    add_foreign_key :user_contacts, :users, column: :contact_id
  end
end
