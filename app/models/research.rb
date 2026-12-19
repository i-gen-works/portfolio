class Research < ApplicationRecord
  has_many :research_recipients, dependent: :destroy
  has_many :respondents, through: :research_recipients, source: :user
  has_many_attached :files
  belongs_to :user
  validates :title, presence: true, length: { maximum: 50 }
  validates :body, presence: true, length: { maximum: 500 }
  validates :deadline, presence: true, comparison: { greater_than: -> { Time.current } }
  enum :r_status, { accepting: 0, closed: 1, completed: 2, draft: 3 }
  def r_status_japanese
    { "accepting" => "回答受付中", "closed" => "回答受付終了", "completed"=> "リサーチ完了" }[r_status]
  end
end
