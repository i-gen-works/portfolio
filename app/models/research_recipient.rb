class ResearchRecipient < ApplicationRecord
  # アソシエーション関係
  belongs_to :user
  belongs_to :research
  has_one :answer, dependent: :destroy

  # ユーザーID関係
  validates :user_id, uniqueness: { scope: :research_id }
  validate :user_must_not_be_requester

  # 回答ステータス関係
  enum :rr_status, { unanswered: 0, answered: 1 }, validate: true
  validate :valid_rr_status_transition,
           on: :update,
           if: :will_save_change_to_rr_status?

  validate :answer_status_consistency

  # 確認日時関係
  validate :confirmed_at_unchangeable,
           on: :update,
           if: :will_save_change_to_confirmed_at?
  validate :confirmed_at_not_allowed_for_draft
  validate :confirmed_at_chronology, if: :confirmed_at?

  around_destroy :allow_answer_destruction, prepend: true

  # 通知の有効期間
  NOTIFICATION_PERIOD = 3.days

  # 検索条件の設定
  scope :new_arrivals, -> {
    threshold = NOTIFICATION_PERIOD.ago

    # researchesテーブルとの結合
    joins(:research)
      .where.not(
        researches: { r_status: [ :draft, :completed ] }
      )
      .where.not(
        researches: { sent_at: nil }
      )
      .where(
        "researches.sent_at > :threshold OR " \
        "research_recipients.created_at > :threshold",
        threshold: threshold
      )
  }

  # 回答ステータスの日本語変換
  def rr_status_japanese
    { "unanswered" => "未回答", "answered" => "回答済" }[rr_status]
  end

  private

  # ユーザーIDが依頼者自身でないことを確認
  def user_must_not_be_requester
    return if research.nil? || user_id.nil?

    if user_id == research.user_id
      errors.add(:user_id, "に依頼者自身を設定することはできません")
    end
  end

  # 回答済から未回答への変更を禁止
  def valid_rr_status_transition
    if rr_status_in_database == "answered" && unanswered?
      errors.add(:rr_status, "を未回答に戻すことはできません")
    end
  end

  # 回答データと"rr_status"との整合性確認
  def answer_status_consistency
    has_answer = persisted? && Answer.exists?(research_recipient_id: id)

    if answered? && !has_answer
      errors.add(:rr_status, "を回答済にするには回答データが必要です")
    elsif unanswered? && has_answer
      errors.add(:rr_status, "と回答データが一致していません")
    end
  end

  # "confirmed_at"の変更を禁止
  def confirmed_at_unchangeable
    if confirmed_at_in_database.present?
      errors.add(:confirmed_at, "は変更できません")
    end
  end

  # 下書き時の"confirmed_at"の設定を禁止
  def confirmed_at_not_allowed_for_draft
    if research&.draft? && confirmed_at.present?
      errors.add(:confirmed_at, "は下書きでは設定できません")
    end
  end

  # "confirmed_at"の時系列確認
  def confirmed_at_chronology
    if research&.sent_at.present? && confirmed_at < research.sent_at
      errors.add(:confirmed_at, "は送信日時以降にしてください")
    end

    if confirmed_at > Time.current
      errors.add(:confirmed_at, "は現在日時以前にしてください")
    end
  end

  # 回答者の削除に伴う回答の削除を許可
  def allow_answer_destruction
    associated_answer = answer

    if associated_answer
      associated_answer.allow_destroy_with_recipient = true
    end

    yield

  ensure
    if associated_answer
      associated_answer.allow_destroy_with_recipient = false
    end
  end
end
