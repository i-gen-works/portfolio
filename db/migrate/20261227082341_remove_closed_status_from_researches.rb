class RemoveClosedStatusFromResearches < ActiveRecord::Migration[8.1]
  def up
    execute "UPDATE researches SET r_status = 0 WHERE r_status = 1"

    remove_check_constraint :researches,
      name: "researches_valid_r_status"

    add_check_constraint :researches,
      "r_status IN (0, 2, 3)",
      name: "researches_valid_r_status"
  end

  def down
    raise ActiveRecord::IrreversibleMigration,
      "移行前のclosedとacceptingを区別できません"
  end
end
