class ResearchesController < ApplicationController
  before_action :authenticate_user!
  before_action :set_research, only: [ :show, :edit, :update, :destroy ]
  before_action :access_permissions, only: [ :show ]
  before_action :owner_permissions, only: [ :edit, :update, :destroy ]
  def new
    @research = Research.new
  end

  def create
    @research = current_user.researches.new(research_params)
    if @research.save
      redirect_to researches_path
    else
      render :new, status: :unprocessable_entity
    end
  end
  def index
    @researches = Research.where(id: current_user.researches.select(:id))
                          .or(Research.where(id: current_user.received_researches.select(:id)))
                          .order(created_at: :desc)
  end

  def show
    if @research.user_id == current_user.id
      @research_recipients = @research.research_recipients.includes(:user)
    else
      @research_recipient = @research.research_recipients.find_by(user_id: current_user.id)
    end
  end

  def edit
  end

  def update
    if @research.update(research_params)
      redirect_to research_path(@research)
    else render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @research.destroy
    redirect_to researches_path, notice: "リサーチを削除しました"
  end

  def complete
    @research = current_user.researches.find(params[:id])

    if @research.update(r_status: :completed)
      redirect_to research_path(@research)
    else
      redirect_to research_path(@research)
    end
  end

  private
  def research_params
    params.require(:research).permit(:title, :body, :deadline)
  end

  def set_research
    @research = Research.find(params[:id])
  end

  def access_permissions
    unless @research.user_id == current_user.id || @research.research_recipients.exists?(user_id: current_user.id)
      raise ActiveRecord::RecordNotFound
    end
  end

  def owner_permissions
    unless @research.user_id == current_user.id
      raise ActiveRecord::RecordNotFound
    end
  end
end
