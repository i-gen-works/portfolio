class ResearchesController < ApplicationController
  before_action :authenticate_user!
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
    @researches = current_user.researches
  end

  def show
    @research = current_user.researches.find(params[:id])
  end

  def edit
    @research = current_user.researches.find(params[:id])
  end

  def update
    @research = current_user.researches.find(params[:id])
    if @research.update(research_params)
      redirect_to research_path(@research)
    else render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    research = current_user.researches.find(params[:id])
    research.destroy
    redirect_to researches_path, notice: "リサーチを削除しました"
  end

  private
  def research_params
    params.require(:research).permit(:title, :body, :deadline)
  end
end
