class GroupMember < ApplicationRecord
  # アソシエーション
  belongs_to :group
  belongs_to :user_contact

  # グループ内での登録者の重複防止
  validates :user_contact_id, uniqueness: { scope: :group_id }

  # グループ所有者の登録ユーザーのみ追加を許可
  validate :same_owner

  private

  # グループと登録ユーザー情報の所有者が一致することを検証
  def same_owner
    return if group.blank? || user_contact.blank?

    unless group.user_id == user_contact.user_id
      errors.add(:user_contact, "はグループ所有者の登録ユーザーである必要があります")
    end
  end
end
