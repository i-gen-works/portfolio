class UserContact < ApplicationRecord
  # アソシエーション
  belongs_to :user
  belongs_to :contact, class_name: "User", foreign_key: :contact_id
  has_many :group_members, dependent: :destroy
  has_many :groups, through: :group_members, source: :group

  # 登録者の重複防止と登録者自身の登録を禁止
  validates :contact_id, uniqueness: { scope: :user_id }
  validate :user_must_not_be_registrant

  # 登録後の所有者変更を禁止
  validate :user_unchangeable,
           on: :update,
           if: :will_save_change_to_user_id?

  # 登録後の登録先ユーザー変更を禁止
  validate :contact_unchangeable,
           on: :update,
           if: :will_save_change_to_contact_id?

  private

  # 登録者自身の登録を禁止
  def user_must_not_be_registrant
    return if contact_id.nil? || user_id.nil?

    if contact_id == user_id
      errors.add(:contact_id, "に自分自身を設定することはできません")
    end
  end

  # 登録済みの所有者変更を禁止
  def user_unchangeable
    errors.add(:user_id, "は変更できません")
  end

  # 登録済みの登録先ユーザー変更を禁止
  def contact_unchangeable
    errors.add(:contact_id, "は変更できません")
  end
end
