class Answer < ApplicationRecord
  belongs_to :research_recipient
  validates :content, presence: true
end
