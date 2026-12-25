class User < ApplicationRecord
  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable, :trackable and :omniauthable
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable

  # リサーチ関連
  has_many :researches, dependent: :destroy
  has_many :research_recipients, dependent: :destroy
  has_many :received_researches, through: :research_recipients, source: :research

  # 登録ユーザー関連
  has_many :user_contacts, dependent: :destroy
  has_many :contacts, through: :user_contacts, source: :contact
  has_many :received_user_contacts,
    class_name: "UserContact",
    foreign_key: :contact_id,
    dependent: :destroy

  # グループ関連
  has_many :groups, dependent: :destroy

  # ユーザーコード関連
  validates :user_code,
    presence: true,
    uniqueness: true,
    length: { in: 4..20 },
    format: { with: /\A[a-zA-Z0-9]+\z/ }
  validate :user_code_unchangeable,
    on: :update,
    if: :will_save_change_to_user_code?

  # ユーザー名関係
  validates :name, presence: true, length: { maximum: 20 }

  # お気に入り登録関係
  has_many :favorites, dependent: :destroy
  has_many :favorite_researches, through: :favorites, source: :research

  private

  # ユーザーコードの変更を禁止
  def user_code_unchangeable
    errors.add(:user_code, "は変更できません")
  end
end
