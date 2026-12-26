class Research < ApplicationRecord
  include FileValidatable

  # アソシエージョン関係
  has_many :research_recipients, dependent: :destroy
  has_many :respondents, through: :research_recipients, source: :user
  has_many_attached :files
  has_many :favorites, dependent: :destroy
  has_many :favorited_users, through: :favorites, source: :user
  belongs_to :user

  # ユーザーID関係
  validate :user_id_unchangeable,
           on: :update,
           if: :will_save_change_to_user_id?

  # リサーチ名関係
  validates :title, presence: true, length: { maximum: 50 }

  # 本文関係
  validates :body, presence: true, unless: :draft?
  validates :body, length: { maximum: 500 }, allow_nil: true

  # 回答期限関係
  validates :deadline, presence: true, unless: :draft?
  validates :deadline,
            comparison: { greater_than: -> { Time.current } },
            allow_nil: true,
            if: :deadline_validation_required?

  # 送信日時関係
  validates :sent_at, absence: true, if: :draft?
  validates :sent_at, presence: true, unless: :draft?
  validate :sent_at_unchangeable,
           on: :update,
           if: :will_save_change_to_sent_at?


  # リサーチステータス関係
  enum :r_status, { accepting: 0, closed: 1, completed: 2, draft: 3 },
                  validate: true
  validate :valid_r_status_transition,
           on: :update,
           if: :will_save_change_to_r_status?

  # "r_status"の日本語表示対応
  def r_status_japanese
    { "accepting" => "回答受付中",
      "closed" => "回答受付終了",
      "completed"=> "リサーチ完了",
      "draft" => "下書き"
    }[r_status]
  end

  private

  # ユーザーIDの変更を禁止する
  def user_id_unchangeable
    errors.add(:user_id, "は変更できません")
  end

  # 下書き以外の新規作成・期限変更・回答受付開始時に期限を検証する
  def deadline_validation_required?
    return false if draft?

    new_record? ||
      will_save_change_to_deadline? ||
      (will_save_change_to_r_status? && accepting?)
  end

  # "r_status"の変更経路を制限する
  def valid_r_status_transition
    allowed_transitions = {
      "draft" => [ "accepting" ],
      "accepting" => [ "closed", "completed" ],
      "closed" => [ "completed" ],
      "completed" => []
    }
    # 変更前からの変更先が許可されたものでなければエラーを返す
    unless allowed_transitions.fetch(r_status_in_database, []).include?(r_status)
      errors.add(:r_status, "を変更できません")
    end
  end

  # 送信後の"sent_at"の変更を禁止する
  def sent_at_unchangeable
    if sent_at_in_database.present?
      errors.add(:sent_at, "は変更できません")
    end
  end
end
