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

  def view
    unless valid_id?(params[:research_id]) && valid_id?(params[:id])
      raise ActiveRecord::RecordNotFound
    end

    research_recipient = current_user
                         .research_recipients
                         .joins(:research)
                         .where.not(
                          researches: { r_status: :draft }
                         )
                         .find_by!(
                          id: params[:id],
                          research_id: params[:research_id]
                         )

    research_recipient.mark_as_viewed!

    @new_arrival_count = nil

    render turbo_stream: [
      turbo_stream.replace(
        "header_notification_count",
        partial: "shared/notification_count",
        locals: {
          count: new_arrival_count,
          element_id: "header_notification_count"
        }
      ),
      turbo_stream.replace(
        "tab_notification_count",
        partial: "shared/notification_count",
        locals: {
          count: new_arrival_count,
          element_id: "tab_notification_count"
        }
      )
    ]
  end
end
