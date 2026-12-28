class AddRequiredFieldsCheckConstraintToResearches < ActiveRecord::Migration[8.1]
  def change
    add_check_constraint :researches,
      "r_status = 3 OR (body IS NOT NULL AND deadline IS NOT NULL AND sent_at IS NOT NULL)",
      name: "researches_required_fields_when_sent"
  end
end
