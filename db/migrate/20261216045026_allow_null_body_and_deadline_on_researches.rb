class AllowNullBodyAndDeadlineOnResearches < ActiveRecord::Migration[8.1]
  def change
    change_column_null :researches, :body, true
    change_column_null :researches, :deadline, true
  end
end
