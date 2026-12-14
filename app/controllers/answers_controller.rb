class AnswersController < ApplicationController
  before_action :authenticate_user!
  before_action :set_research_recipient, only: [ :new, :create ]

  def new
    @answer = @research_recipient.build_answer
  end

  def create
    unless @research_recipient.unanswered?
      redirect_to research_path(@research_recipient.research)
      return
    end

    @answer = @research_recipient.build_answer(answer_params)
    if @answer.save
      @research_recipient.update(rr_status: :answered)
      redirect_to research_path(@research_recipient.research)
    else
      render :new, status: :unprocessable_entity
    end
  end

  def confirm
    @research = current_user.researches.find(params[:research_id])
    @research_recipient = @research.research_recipients.find(params[:research_recipient_id])
    @answer = @research_recipient.answer

    if @answer.nil?
      redirect_to research_path(@research)
    end

    if @answer.confirmed_at.nil?
      @answer.update!(confirmed_at: Time.current)
    end

    redirect_to research_path(@research), notice: "#{@research_recipient.user.name}さんの回答を確認しました"
  end

  private
  def answer_params
    params.require(:answer).permit(:content, files: [])
  end

  def set_research_recipient
    @research_recipient = current_user.research_recipients.find(params[:research_recipient_id])
  end
end
