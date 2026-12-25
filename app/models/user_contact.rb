class UserContact < ApplicationRecord
  # アソシエーション関係
  belongs_to :user
  belongs_to :contact, class_name: "User", foreign_key: :contact_id
  has_many :group_members, dependent: :destroy
  has_many :groups, through: :group_members, source: :group

  # バリデーション
  validates :contact_id, uniqueness: { scope: :user_id }
end
