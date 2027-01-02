class FavoritesController < ApplicationController
  before_action :authenticate_user!
  before_action :set_research, only: [ :create, :destroy ]

  def create
    # ログインユーザーがお気に入りを登録済みの場合は見つける
    # ログインユーザーがお気に入りを登録済みでない場合は作成する
    current_user.favorites.find_or_create_by!(
      research: @research
    )

    # お気に入り登録成功時のレスポンスを返す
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
    # ログインユーザーのお気に入り登録を見つける
    favorite =current_user.favorites.find_by(
      research_id: @research.id
    )

    # お気に入りを削除する
    favorite&.destroy!

    # お気に入り削除成功時のレスポンスを返す
    respond_favorite(false)
  end

  private

  # 対象リサーチの設定
  def set_research
    # リサーチIDの妥当性確認
    unless valid_id?(params[:research_id])
      raise ActiveRecord::RecordNotFound
    end

    @research =Research.where.not(r_status: :draft)
                       .find(params[:research_id])

    # リサーチの依頼者または回答者でない場合はアクセスを拒否
    unless @research.user_id == current_user.id ||
           @research.research_recipients.exists?(
            user_id: current_user.id
           )
      raise ActiveRecord::RecordNotFound
    end
  end

  # お気に入り登録・削除後のレスポンスを返す
  def respond_favorite(favorited)
    # 一覧画面での処理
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

    # Turbo StreamとHTMLの両方に対応するレスポンスを返す
    # Turbo Streamではお気に入りボタンの部分テンプレートを置き換える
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

      # HTML形式のリクエストに対しては、リダイレクトを行う
      format.html do
        if params[:source] == "show"
          redirect_to research_path(@research), status: :see_other
        else
          redirect_to researches_path(index_params), status: :see_other
        end
      end
    end
  end

  # 一覧画面表示のためのパラメータ
  def index_params
    params.permit(:role, :filter, :sort, :search, :page).to_h
  end
end
