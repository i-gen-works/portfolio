class GroupMember < ApplicationRecord
  # アソシエーション関係
  belongs_to :group
  belongs_to :user_contact

  # バリデーション
  validates :user_contact_id, uniqueness: { scope: :group_id }
  validate :same_owner

  private

  def same_owner
    return if group.blank? || user_contact.blank?

    unless group.user_id == user_contact.user_id
      errors.add(:user_contact, "はグループ所有者の登録ユーザーである必要があります")
    end
  end
end
