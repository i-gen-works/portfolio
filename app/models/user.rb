class User < ApplicationRecord
  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable, :trackable and :omniauthable
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable

  has_many :researches, dependent: :destroy
  has_many :research_recipients, dependent: :destroy
  has_many :received_researches, through: :research_recipients, source: :research

  validates :user_code, presence: true,
                        uniqueness: true,
                        length: { in: 4..20 },
                        format: { with: /\A[a-zA-Z0-9]+\z/ } # 半角英数字のみ許可
  validate :user_code_unchangeable,
           on: :update,
           if: :will_save_change_to_user_code?

  validates :name, presence: true, length: { maximum: 20 }

  private

  # ユーザーコードの変更を禁止
  def user_code_unchangeable
    errors.add(:user_code, "は変更できません")
  end
end
