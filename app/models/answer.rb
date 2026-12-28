class Answer < ApplicationRecord
  # 添付ファイルの共通バリデーション
  include FileValidatable

  # アソシエーション
  belongs_to :research_recipient
  has_many_attached :files

  # 回答ごとの二重登録防止
  validates :research_recipient_id, uniqueness: true

  # 回答本文の必須入力・文字数制限
  validates :content, presence: true, length: { maximum: 100 }

  # 回答確認日時の制約
  validates :confirmed_at, absence: true, on: :create
  validate :confirmed_at_unchangeable,
           on: :update,
           if: :will_save_change_to_confirmed_at?
  validate :confirmed_at_chronology, if: :confirmed_at?

  # 回答可能なリサーチへの回答に限定
  validate :research_must_be_answerable, on: :create

  # 回答登録後の所属先変更を禁止
  validate :research_recipient_unchangeable,
           on: :update,
           if: :will_save_change_to_research_recipient_id?

  # 回答登録時に回答者のステータスを更新
  after_create :mark_recipient_as_answered

  # 回答者の削除に伴う回答削除の許可フラグ
  attr_accessor :allow_destroy_with_recipient

  # 回答単独での削除を関連データの削除処理より先に制限
  before_destroy :prevent_independent_destroy, prepend: true

  private

  # 確認日時の変更を禁止
  def confirmed_at_unchangeable
    if confirmed_at_in_database.present?
      errors.add(:confirmed_at, "は変更できません")
    end
  end

  # 回答確認日時を回答作成日時から現在日時までに制限
  def confirmed_at_chronology
    if created_at.present? && confirmed_at < created_at
      errors.add(:confirmed_at, "は回答作成日時以降にしてください")
    end

    if confirmed_at > Time.current
      errors.add(:confirmed_at, "は現在日時以前にしてください")
    end
  end

  # 下書き・完了済みのリサーチへの回答を禁止
  def research_must_be_answerable
    unless research_recipient&.research&.answerable?
      errors.add(:base, "このリサーチには回答できません")
    end
  end

  # 登録済の回答の関連先変更を禁止
  def research_recipient_unchangeable
    errors.add(:research_recipient_id, "は変更できません")
  end

  # 回答ステータスを回答済に更新
  # エラー時は回答をロールバックする。
  def mark_recipient_as_answered
    research_recipient.update!(rr_status: :answered)
  end

  # 回答者の削除に伴う場合のみ回答の削除を許可
  def prevent_independent_destroy
    return if allow_destroy_with_recipient

    errors.add(:base, "回答のみを削除することはできません")
    throw(:abort)
  end
end
