class AddSelfContactCheckConstraintToUserContacts < ActiveRecord::Migration[8.1]
  def change
    add_check_constraint :user_contacts,
      "user_id <> contact_id",
      name: "user_contacts_prevent_self_contact"
  end
end
