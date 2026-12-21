class FavoritesController < ApplicationController
  before_action :authenticate_user!
  before_action :set_research, only: [ :create, :destroy ]

  def create
    current_user.favorites.find_or_create_by!(
      research: @research
    )

    respond_favorite(true)

  rescue ActiveRecord::RecordNotUnique
    redirect_to researches_path,
    alert: "お気に入り登録に失敗しました",
    status: :see_other

  rescue ActiveRecord::RecordInvalid
    redirect_to researches_path,
    alert: "お気に入り登録に失敗しました",
    status: :see_other
  end

  def destroy
    favorite =current_user.favorites.find_by(
      research_id: @research.id
    )

    favorite&.destroy!

    respond_favorite(false)
  end

  private

  def set_research
    unless valid_id?(params[:research_id])
      raise ActiveRecord::RecordNotFound
    end

    @research =Research.where.not(r_status: :draft)
                       .find(params[:research_id])

    unless @research.user_id == current_user.id ||
           @research.research_recipients.exists?(
            user_id: current_user.id
           )
      raise ActiveRecord::RecordNotFound
    end
  end

  def respond_favorite(favorited)
    if params[:source] == "index" &&
       params[:role] == "favorite"

       redirect_to researches_path(
        role: "favorite",
        filter: params[:filter],
        sort: params[:sort],
        search: params[:search]
       ), status: :see_other

       return
    end

    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: turbo_stream.replace(
          "favorite_button_#{@research.id}",
          partial: "favorites/favorite_button",
          locals: {
            research: @research,
            favorited: favorited,
            source: params[:source] == "show" ? "show" : "index",
            index_params: index_params
          }
        )
      end

      format.html do
        if params[:source] == "show"
          redirect_to research_path(@research), status: :see_other
        else
          redirect_to researches_path(index_params), status: :see_other
        end
      end
    end
  end

  def index_params
    params.permit(:role, :filter, :sort, :search, :page).to_h
  end
end
