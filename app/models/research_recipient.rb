class ResearchRecipient < ApplicationRecord
  # アソシエーション
  belongs_to :user
  belongs_to :research
  has_one :answer, dependent: :destroy

  # 同一リサーチ内での回答者の重複防止
  validates :user_id, uniqueness: { scope: :research_id }

  # 依頼者自身の回答者登録を禁止
  validate :user_must_not_be_requester

  # リサーチ登録後のユーザー変更を禁止
  validate :user_unchangeable,
           on: :update,
           if: :will_save_change_to_user_id?

  # リサーチ登録後の所属先変更を禁止
  validate :research_unchangeable,
           on: :update,
           if: :will_save_change_to_research_id?

  # 回答ステータスの定義・遷移制約
  enum :rr_status, { unanswered: 0, answered: 1 }, validate: true
  validate :valid_rr_status_transition,
           on: :update,
           if: :will_save_change_to_rr_status?

  # 回答ステータスと回答データの整合性を検証
  validate :answer_status_consistency

  # リサーチ確認日時の制約
  validate :confirmed_at_unchangeable,
           on: :update,
           if: :will_save_change_to_confirmed_at?
  validate :confirmed_at_not_allowed_for_draft
  validate :confirmed_at_chronology, if: :confirmed_at?

  # 回答者の削除処理中のみ関連する回答の削除を許可
  around_destroy :allow_answer_destruction, prepend: true

  # 新着通知の有効期間
  NOTIFICATION_PERIOD = 7.days

  # 新着通知の対象となる回答者情報を抽出
  scope :new_arrivals, -> {
    threshold = NOTIFICATION_PERIOD.ago

    # researchesテーブルとの結合
    joins(:research)
      # 回答者から依頼者への確認通知が未送付のリサーチ
      .where(
        research_recipients: { confirmed_at: nil }
      )
      # 下書き・完了済みのリサーチを除外
      .where.not(
        researches: { r_status: [ :draft, :completed ] }
      )
      # 送信日時が未設定のリサーチを除外
      .where.not(
        researches: { sent_at: nil }
      )
      # リサーチの送信日時または回答者の登録日時が通知期間内
      .where(
        "researches.sent_at > :threshold OR " \
        "research_recipients.created_at > :threshold",
        threshold: threshold
      )
  }

  # 回答ステータスの日本語表示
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

  # 登録済のリサーチのユーザー変更を禁止
  def user_unchangeable
    errors.add(:user_id, "は変更できません")
  end

  # 登録済のリサーチの関連先変更を禁止
  def research_unchangeable
    errors.add(:research_id, "は変更できません")
  end

  # 回答済から未回答への変更を禁止
  def valid_rr_status_transition
    if rr_status_in_database == "answered" && unanswered?
      errors.add(:rr_status, "を未回答に戻すことはできません")
    end
  end

  # 回答データと回答ステータスとの整合性確認
  def answer_status_consistency
    has_answer = persisted? && Answer.exists?(research_recipient_id: id)

    if answered? && !has_answer
      errors.add(:rr_status, "を回答済にするには回答データが必要です")
    elsif unanswered? && has_answer
      errors.add(:rr_status, "と回答データが一致していません")
    end
  end

  # リサーチ確認日時の変更・削除を禁止
  def confirmed_at_unchangeable
    if confirmed_at_in_database.present?
      errors.add(:confirmed_at, "は変更できません")
    end
  end

  # 下書きのリサーチへの確認日時の設定を禁止
  def confirmed_at_not_allowed_for_draft
    if research&.draft? && confirmed_at.present?
      errors.add(:confirmed_at, "は下書きでは設定できません")
    end
  end

  # リサーチ確認日時を送信日時から現在日時までに制限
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

    # 回答削除の許可フラグを有効化
    if associated_answer
      associated_answer.allow_destroy_with_recipient = true
    end

    # 回答者および関連する回答の削除処理を実行
    yield

  ensure
    # 削除処理の成否にかかわらず許可フラグを無効化
    if associated_answer
      associated_answer.allow_destroy_with_recipient = false
    end
  end
end
