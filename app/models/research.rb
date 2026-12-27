class Research < ApplicationRecord
  # 添付ファイルの共通バリデーション
  include FileValidatable

  # アソシエーション
  has_many :research_recipients, dependent: :destroy
  has_many :respondents, through: :research_recipients, source: :user
  has_many_attached :files
  has_many :favorites, dependent: :destroy
  has_many :favorited_users, through: :favorites, source: :user
  belongs_to :user

  # リサーチ登録後の依頼者変更を禁止
  validate :user_id_unchangeable,
           on: :update,
           if: :will_save_change_to_user_id?

  # リサーチ名の必須入力・文字数制限
  validates :title, presence: true, length: { maximum: 50 }

  # 本文の必須入力・文字数制限（下書き時は未入力を許可）
  validates :body, presence: true, unless: :draft?
  validates :body, length: { maximum: 500 }, allow_nil: true

  # 回答期限の必須入力・未来日時の制約（下書き時は検証対象外）
  validates :deadline, presence: true, unless: :draft?
  validates :deadline,
            comparison: { greater_than: -> { Time.current } },
            allow_nil: true,
            if: :deadline_validation_required?

  # 送信日時の設定制約・送信後の変更禁止
  validates :sent_at, absence: true, if: :draft?
  validates :sent_at, presence: true, unless: :draft?
  validates :sent_at,
            comparison: { less_than_or_equal_to: -> { Time.current } },
            allow_nil: true
  validate :sent_at_unchangeable,
           on: :update,
           if: :will_save_change_to_sent_at?

  # リサーチステータスの定義・遷移制約
  enum :r_status, { accepting: 0, closed: 1, completed: 2, draft: 3 },
                  validate: true
  validate :valid_r_status_transition,
           on: :update,
           if: :will_save_change_to_r_status?
  validate :closed_chronology, if: :closed?

  # 回答可否の判定
  def answerable?
    accepting? || closed?
  end

  # 回答期限超過の判定
  def overdue?
    answerable? && deadline.present? && deadline <= Time.current
  end

  # リサーチステータスの日本語表示対応
  def r_status_japanese
    return "回答期限超過" if overdue?
    { "accepting" => "回答受付中",
      "closed" => "回答受付中（期限超過）",
      "completed" => "リサーチ完了",
      "draft" => "下書き"
    }[r_status]
  end

  private

  # 登録済みのリサーチと依頼者の関連付けを変更不可とする
  def user_id_unchangeable
    errors.add(:user_id, "は変更できません")
  end

  # 下書き以外の新規作成・期限変更・回答受付開始時に期限を検証
  def deadline_validation_required?
    return false if draft?

    new_record? ||
      will_save_change_to_deadline? ||
      (will_save_change_to_r_status? && accepting?)
  end

  # リサーチステータスの変更経路を制限する
  def valid_r_status_transition
    allowed_transitions = {
      "draft" => [ "accepting" ],
      "accepting" => [ "closed", "completed" ],
      "closed" => [ "completed" ],
      "completed" => []
    }
    # 許可されていないステータスへの変更を禁止
    unless allowed_transitions.fetch(r_status_in_database, []).include?(r_status)
      errors.add(:r_status, "を変更できません")
    end
  end

  # 設定済みの送信日時の変更・削除を禁止
  def sent_at_unchangeable
    if sent_at_in_database.present?
      errors.add(:sent_at, "は変更できません")
    end
  end

  # 回答期限内のclosedへの設定を禁止
  def closed_chronology
    return if deadline.blank?

    if deadline > Time.current
      errors.add(:r_status, "は回答期限内に期限超過へ変更できません")
    end
  end
end
