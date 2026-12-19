class Answer < ApplicationRecord
  include FileValidatable

  belongs_to :research_recipient
  has_many_attached :files

  validates :research_recipient_id, uniqueness: true # 回答の二重登録を禁止

  validates :content, presence: true, length: { maximum: 100 }

  validates :confirmed_at, absence: true, on: :create
  validate :confirmed_at_unchangeable,
           on: :update,
           if: :will_save_change_to_confirmed_at?
  validate :confirmed_at_chronology, if: :confirmed_at? # "confirmed_at"の存在時のみ確認

  validate :research_accepting_answers, on: :create

  validate :research_recipient_unchangeable,
           on: :update,
           if: :will_save_change_to_research_recipient_id? # "research_recipient_id"が変更される場合のみ発動

  after_create :mark_recipient_as_answered # "rr_status"の更新はモデルで実施

  attr_accessor :allow_destroy_with_recipient

  before_destroy :prevent_independent_destroy, prepend: true

  private

  # "confirmed_at"の変更を禁止
  def confirmed_at_unchangeable
    if confirmed_at_in_database.present?
      errors.add(:confirmed_at, "は変更できません")
    end
  end

  # "confirmed_at"の時系列確認
  def confirmed_at_chronology
    if created_at.present? && confirmed_at < created_at
      errors.add(:confirmed_at, "は回答作成日時以降にしてください")
    end

    if confirmed_at > Time.current
      errors.add(:confirmed_at, "は現在日時以前にしてください")
    end
  end

  # "r_status"が回答受付中のみ回答を許可
  def research_accepting_answers
    unless research_recipient&.research&.accepting?
      errors.add(:base, "回答受付中のリサーチにのみ回答できます")
    end
  end

  # 登録済の"Answer"の所属先の変更を禁止
  def research_recipient_unchangeable
    errors.add(:research_recipient_id, "は変更できません")
  end

  # 回答後、"rr_status"を回答済に更新。エラー時は回答をロールバックする。
  def mark_recipient_as_answered
    research_recipient.update!(rr_status: :answered)
  end

  # 回答単独での削除を禁止
  def prevent_independent_destroy
    return if allow_destroy_with_recipient

    errors.add(:base, "回答のみを削除することはできません")
    throw(:abort)
  end
end
