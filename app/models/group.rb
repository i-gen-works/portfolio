class Group < ApplicationRecord
  # アソシエーション
  belongs_to :user
  has_many :group_members, dependent: :destroy
  has_many :user_contacts, through: :group_members, source: :user_contact

  # グループ名の必須入力・文字数制限
  # 同一ユーザー内でのグループ名の重複防止
  validates :name, presence: true,
                   length: { maximum: 20 },
                   uniqueness: { scope: :user_id }

  # グループ登録後の所有者変更を禁止
  validate :user_unchangeable,
           on: :update,
           if: :will_save_change_to_user_id?

  private

  # 登録済みのグループの所有者変更を禁止
  def user_unchangeable
    errors.add(:user_id, "は変更できません")
  end
end
