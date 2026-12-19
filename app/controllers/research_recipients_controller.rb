class ResearchRecipientsController < ApplicationController
  before_action :authenticate_user!

  def confirm
    unless valid_id?(params[:id]) && valid_id?(params[:research_id])
      raise ActiveRecord::RecordNotFound
    end

    @research_recipient = current_user.research_recipients.find_by!(
      id: params[:id],
      research_id: params[:research_id]
    )

    # リサーチが下書きの場合は確認操作を禁止する
    if @research_recipient.research.draft?
      raise ActiveRecord::RecordNotFound
    end

    if @research_recipient.confirmed_at.nil?
      unless @research_recipient.update(confirmed_at: Time.current)
        redirect_to research_path(@research_recipient.research),
          alert: "処理に失敗しました",
          status: :see_other
        return
      end
    end

    redirect_to research_path(@research_recipient.research),
      notice: "確認ボタンが押されました",
      status: :see_other
  end

  private

  def valid_id?(id)
    id.is_a?(String) && id.match?(/\A[1-9][0-9]*\z/)
  end
end
