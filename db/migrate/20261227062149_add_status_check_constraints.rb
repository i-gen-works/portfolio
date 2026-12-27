class AddStatusCheckConstraints < ActiveRecord::Migration[8.1]
  def change
    add_check_constraint :researches,
      "r_status IN (0, 1, 2, 3)",
      name: "researches_valid_r_status"

    add_check_constraint :research_recipients,
      "rr_status IN (0, 1)",
      name: "research_recipients_valid_rr_status"
  end
end
