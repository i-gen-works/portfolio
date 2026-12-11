class Research < ApplicationRecord
  has_many :research_recipients, dependent: :destroy
  has_many :respondents, through: :research_recipients, source: :user
  has_many_attached :files
  belongs_to :user
  validates :title, presence: true
  validates :body, presence: true
  validates :deadline, presence: true
  enum :r_status, { accepting: 0, closed: 1, completed: 2 }
  def r_status_japanese
    { "accepting" => "回答受付中", "closed" => "回答受付終了", "completed"=> "リサーチ完了" }[r_status]
  end
end
