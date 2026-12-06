class Research < ApplicationRecord
  belongs_to :user
  validates :title, presence: true
  validates :body, presence: true
  validates :deadline, presence: true
  enum :r_status, { accepting: 0, closed: 1, completed: 2 }
end
