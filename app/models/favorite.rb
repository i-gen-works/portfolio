class Favorite < ApplicationRecord
  # アソシエーション
  belongs_to :user
  belongs_to :research

  # お気に入りの重複防止
  validates :research_id, uniqueness: { scope: :user_id }

  # 登録可能なリサーチを制限
  validate :research_must_be_accessible

  private

  # 下書き・閲覧権限のないリサーチのお気に入り登録を禁止
  def research_must_be_accessible
    return if user.blank? || research.blank?

    # 下書きのお気に入り登録禁止
    if research.draft?
      errors.add(:research, "下書きはお気に入り登録できません")

    # 依頼者・回答者以外は登録不可
    elsif research.user_id != user_id &&
          !research.research_recipients.exists?(user_id: user_id)
      errors.add(:research, "閲覧権限がありません")
    end
  end
end
