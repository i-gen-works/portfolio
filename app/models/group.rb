class Group < ApplicationRecord
  # アソシエーション関係
  belongs_to :user
  has_many :group_members, dependent: :destroy
  has_many :user_contacts, through: :group_members, source: :user_contact

  # バリデーション
  validates :name, presence: true,
                   length: { maximum: 20 },
                   uniqueness: { scope: :user_id }
end
