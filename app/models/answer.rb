class Answer < ApplicationRecord
  belongs_to :research_recipient
  has_many_attached :files
  validates :content, presence: true
end
