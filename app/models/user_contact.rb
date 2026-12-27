class UserContact < ApplicationRecord
  # アソシエーション関係
  belongs_to :user
  belongs_to :contact, class_name: "User", foreign_key: :contact_id
  has_many :group_members, dependent: :destroy
  has_many :groups, through: :group_members, source: :group

  # バリデーション
  validates :contact_id, uniqueness: { scope: :user_id }
  validate :user_must_not_be_registrant

  private

  # 登録者自身の登録を禁止
  def user_must_not_be_registrant
    return if contact_id.nil? || user_id.nil?

    if contact_id == user_id
      errors.add(:contact_id, "に自分自身を設定することはできません")
    end
  end
end
