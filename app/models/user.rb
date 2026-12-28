class User < ApplicationRecord
  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable, :trackable and :omniauthable
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable

  # アソシエーション
  has_many :researches, dependent: :destroy
  has_many :research_recipients, dependent: :destroy
  has_many :received_researches, through: :research_recipients, source: :research
  has_many :user_contacts, dependent: :destroy
  has_many :contacts, through: :user_contacts, source: :contact
  has_many :received_user_contacts,
    class_name: "UserContact",
    foreign_key: :contact_id,
    dependent: :destroy
  has_many :groups, dependent: :destroy
  has_many :favorites, dependent: :destroy
  has_many :favorite_researches, through: :favorites, source: :research

  # ユーザーコードの必須入力・一意制約・文字数制限・使用可能文字
  validates :user_code,
    presence: true,
    uniqueness: true,
    length: { in: 4..20 },
    format: { with: /\A[a-zA-Z0-9]+\z/ }

  # 設定したユーザーコードの変更を禁止
  validate :user_code_unchangeable,
    on: :update,
    if: :will_save_change_to_user_code?

  # ユーザー名の必須入力・文字数制限
  validates :name, presence: true, length: { maximum: 20 }

  private

  # 設定したユーザーコードの変更を禁止
  def user_code_unchangeable
    errors.add(:user_code, "は変更できません")
  end
end
