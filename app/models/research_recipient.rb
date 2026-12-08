class ResearchRecipient < ApplicationRecord
  belongs_to :user
  belongs_to :research
  has_one :answer, dependent: :destroy
  validates :user_id, uniqueness: { scope: :research_id }
  enum :rr_status, { unanswered: 0, answered: 1 }

  def rr_status_japanese
    { "unanswered" => "未回答", "answered" => "回答済" }[rr_status]
  end
end
