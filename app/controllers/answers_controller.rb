class AnswersController < ApplicationController
  before_action :authenticate_user!
  before_action :set_research_recipient,
                :ensure_not_draft,
                :ensure_accepting,
                :ensure_unanswered,
                only: [ :new, :create ]

  def new
    @answer = Answer.new(research_recipient: @research_recipient)
  end

  def create
    @answer = Answer.new(answer_params)
    @answer.research_recipient = @research_recipient

    @answer.save!

    redirect_to research_path(@research_recipient.research),
      notice: "回答を送信しました",
      status: :see_other

  rescue ActiveRecord::RecordInvalid => e
    if e.record != @answer
      @answer.errors.add(:base, "回答ステータスを更新できませんでした")
    end

    @reselect_files = Array(answer_params[:files]).reject(&:blank?).present?

    render :new, status: :unprocessable_entity
  end

  # 依頼者による回答確認通知
  def confirm
    unless valid_id?(params[:research_id]) && valid_id?(params[:research_recipient_id])
      raise ActiveRecord::RecordNotFound
    end

    @research = current_user.researches.find(params[:research_id])

    # リサーチが下書きの場合は回答確認を禁止する
    if @research.draft?
      raise ActiveRecord::RecordNotFound
    end

    @research_recipient = @research.research_recipients.find(params[:research_recipient_id])
    @answer = @research_recipient.answer

    # 回答が存在しない場合の処理
    if @answer.nil?
      redirect_to research_path(@research), alert: "回答が登録されていません", status: :see_other
      return
    end

    # 回答確認日時の登録
    if @answer.confirmed_at.nil?
      unless @answer.update(confirmed_at: Time.current)
        redirect_to research_path(@research), alert: "処理に失敗しました", status: :see_other
        return
      end
    end

    redirect_to research_path(@research),
      notice: "#{@research_recipient.user.name}さんの回答を確認しました",
      status: :see_other
  end

  private

  # before_actionのメソッド
  # 回答者情報の取得
  def set_research_recipient
    unless valid_id?(params[:research_id]) && valid_id?(params[:research_recipient_id])
      raise ActiveRecord::RecordNotFound
    end

    @research_recipient = current_user.research_recipients.find_by!(
      id: params[:research_recipient_id],
      research_id: params[:research_id]
    )
  end

  # リサーチが下書きの場合は回答確認を禁止する
  def ensure_not_draft
    if @research_recipient.research.draft?
      raise ActiveRecord::RecordNotFound
    end
  end

  # 回答受付中でないリサーチへの回答を禁止
  def ensure_accepting
    unless @research_recipient.research.accepting?
      redirect_to research_path(@research_recipient.research),
        alert: "このリサーチは回答を受け付けていません",
        status: :see_other
    end
  end

  # 二重回答を禁止
  def ensure_unanswered
    if !@research_recipient.unanswered? || @research_recipient.answer.present?
      redirect_to research_path(@research_recipient.research),
        alert: "既に回答済み、または回答が登録されています。",
        status: :see_other
    end
  end

  # IDの形式確認
  def valid_id?(id)
    id.is_a?(String) && id.match?(/\A[1-9][0-9]*\z/)
  end

  def answer_params
    params.require(:answer).permit(:content, files: [])
  end
end
