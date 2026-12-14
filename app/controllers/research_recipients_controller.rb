class ResearchRecipientsController < ApplicationController
  before_action :authenticate_user!

  def search
    @research = current_user.researches.find(params[:research_id])
    @user = User.find_by(user_code: params[:user_code])
  end

  def create
    @research = current_user.researches.find(params[:research_id])
    @user = User.find_by(id: params[:user_id])
      unless @user
        redirect_to research_path(@research), alert: "ユーザーが見つかりませんでした"
      return
      end
    @research_recipient = @research.research_recipients.new(user: @user)
    if @research_recipient.save
      redirect_to research_path(@research), notice: "登録しました"
    else
      redirect_to research_path(@research), alert: "登録できませんでした。すでに登録されている可能性があります。"
    end
  end

  def destroy
    @research = current_user.researches.find(params[:research_id])
    @research_recipient = @research.research_recipients.find(params[:id])
    @research_recipient.destroy
    redirect_to research_path(@research)
  end

  def confirm
    @research_recipient = current_user.research_recipients.find_by!(
      id: params[:id],
      research_id: params[:research_id]
    )

    if @research_recipient.confirmed_at.nil?
      @research_recipient.update!(confirmed_at: Time.current)
    end

    redirect_to research_path(@research_recipient.research), notice: "確認ボタンが押されました"
  end
end
