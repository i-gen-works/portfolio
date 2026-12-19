class ChangeDefaultRStatusOnResearches < ActiveRecord::Migration[8.1]
  def change
    change_column_default :researches, :r_status, from: 0, to: 3
  end
end
