class Favorite < ApplicationRecord
  belongs_to :user
  belongs_to :research

  validates :research_id, uniqueness: { scope: :user_id }

  validate :research_must_be_accessible

  private

  def research_must_be_accessible
    return if user.blank? || research.blank?

    if research.draft?
      errors.add(:research, "下書きはお気に入り登録できません")
    elsif research.user_id != user_id &&
          !research.research_recipients.exists?(user_id: user_id)
      errors.add(:research, "閲覧権限がありません")
    end
  end
end
