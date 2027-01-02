class AddLengthCheckConstraints < ActiveRecord::Migration[8.1]
  def change
    add_check_constraint :users,
                         "length(name) <= 20",
                         name: "users_name_length"

    add_check_constraint :users,
                         "length(user_code) BETWEEN 4 AND 20",
                         name: "users_user_code_length"

    add_check_constraint :researches,
                         "length(title) <= 50",
                         name: "researches_title_length"

    add_check_constraint :researches,
                         "length(body) <= 500",
                         name: "researches_body_length"

    add_check_constraint :answers,
                         "length(content) <= 100",
                         name: "answers_content_length"

    add_check_constraint :groups,
                         "length(name) <= 20",
                         name: "groups_name_length"
  end
end
