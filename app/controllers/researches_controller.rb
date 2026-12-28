class ResearchesController < ApplicationController
  include ResearchAuthorization
  include ResearchRecipientForm

  before_action :authenticate_user!

  before_action :set_research, only: [ :show, :edit, :update, :destroy ]
  before_action :access_permissions, only: [ :show ]
  before_action :owner_permissions, only: [ :edit, :update, :destroy ]
  before_action :editable_permissions, only: [ :edit, :update ]

  before_action :set_registered_users, only: [ :new, :create, :edit, :update ]
  before_action :set_groups, only: [ :new, :create, :edit, :update ]

  def new
    @research = Research.new
    @user_ids = []
    setup_new_form
  end

  def create
    set_recipient_ids

    @research = current_user.researches.new(research_params)

    # リサーチステータスの処理
    if params[:draft].present?
      @research.r_status = :draft
    else # 送信の場合の処理
      @research.r_status = :accepting
      @research.sent_at = Time.current
    end

    # 回答者IDの妥当性確認
    unless valid_recipient_ids?
      @research.errors.add(:base, @recipient_error)
      @recipient_error = nil

      render_new_with_errors
      return
    end

    # 送信時は回答者を必須とする
    if !@research.draft? && @user_ids.empty?
      @research.errors.add(:base, "回答者を1人以上設定してください")

      render_new_with_errors
      return
    end

    # リサーチと回答者情報を一体として保存
    begin
      Research.transaction do
        @research.save!

        # 回答者の登録
        @user_ids.each do |user_id|
          @research.research_recipients.create!(user_id: user_id)
        end
      end

      # "notice"の処理
      if @research.draft?
        redirect_to researches_path,
        notice: "リサーチの下書きを保存しました",
        status: :see_other
      else
        redirect_to researches_path,
        notice: "リサーチを送信しました",
        status: :see_other
      end

    # 保存に失敗した時の処理
    rescue ActiveRecord::RecordInvalid => e

      # 回答者登録が失敗した場合
      if e.record != @research
        @research.errors.add(:base, "回答者の登録に失敗しました")
      end

      render_new_with_errors
    end
  end

  def index
    # タブ、フィルター、ソートの表示設定
    # 初期値：「マイリサーチ」タブ
    @role = %w[requester respondent draft favorite].include?(params[:role]) ?
            params[:role] : "requester"
    # 初期値：「すべてのリサーチ」を表示
    @filter = %w[all unfinished completed].include?(params[:filter]) ?
              params[:filter] : "all"
    # 初期値：「作成日が遅い順」に並ぶ
    @sort = %w[created_asc created_desc deadline_asc deadline_desc].include?(params[:sort]) ?
            params[:sort] : "created_desc"

    # 「マイリサーチ」、「下書き以外の回答依頼をされているリサーチ」を"@researches"に格納
    @researches = Research.where(id: current_user.researches.select(:id))
                          .or(
                            Research.where(id: current_user.received_researches.select(:id))
                                    .where.not(r_status: :draft)
                          )
                          .includes(:user)

    # リサーチの検索（リサーチ名、または、本文の部分一致検索）
    if params[:search].present? && params[:search].is_a?(String)

      # 特殊文字も通常文字として検索
      keyword = ActiveRecord::Base.sanitize_sql_like(params[:search])

      @researches = @researches.where(
        "title LIKE ? ESCAPE '\\' OR body LIKE ? ESCAPE '\\' ",
        "%#{keyword}%", "%#{keyword}%"
      )
    end

    # タブの表示条件
    case @role
    # マイリサーチ（下書き以外）
    when "requester"
      @researches = @researches.where(user_id: current_user.id)
                               .where.not(r_status: :draft)

    # 下書き以外の回答依頼をされているリサーチ
    when "respondent"
      @researches = @researches.where(id: current_user.received_researches.select(:id))
                               .where.not(r_status: :draft)

    # 自分が作成した下書き
    when "draft"
      @researches = @researches.where(user_id: current_user.id, r_status: :draft)

    # お気に入りのリサーチ
    when "favorite"
      @researches = @researches.where(
        id: current_user.favorites.select(:research_id)
      ).where.not(r_status: :draft)
    end

    # フィルターの表示条件
    case @filter
    # 未了のリサーチ
    when "unfinished"
      @researches = @researches.where.not(r_status: :completed)

    # 完了のリサーチ
    when "completed"
      @researches = @researches.where(r_status: :completed)
    end

    # ソートの表示条件
    case @sort
    # 作成日の早い順
    when "created_asc"
      @researches = @researches.order(created_at: :asc)

    # 作成日の遅い順
    when "created_desc"
      @researches = @researches.order(created_at: :desc)

    # 回答期限の早い順
    when "deadline_asc"
      @researches = @researches.order(deadline: :asc)

    # 回答期限の遅い順
    when "deadline_desc"
      @researches = @researches.order(deadline: :desc)
    end

    # ページネーションの設定（1ページにつき、3リサーチを表示）
    @researches = @researches.page(params[:page]).per(3)

    # 表示するリサーチに対する自分の回答者情報を取得
    @research_recipients = current_user.research_recipients
                                       .where(research_id: @researches.map(&:id))
                                       .index_by(&:research_id)

    # お気に入り情報
    @favorite_research_ids = current_user.favorites
                                         .where(
                                          research_id: @researches.map(&:id)
                                         )
                                         .pluck(:research_id)
                                         .to_set

    # 新着通知情報
    @new_arrival_research_ids = current_user.research_recipients
                                .new_arrivals
                                .where(research_id: @researches.map(&:id))
                                .pluck(:research_id)
                                .to_set
  end

  def show
    if @research.user_id == current_user.id
      # 回答者一覧の取得（添付ファイル関連情報も取得）
      @research_recipients = @research.research_recipients
                                      .includes(:user, answer: { files_attachments: :blob })

      # 回答者のカウント
      @recipient_count = @research_recipients.length
      # 回答者のうち回答済をカウント
      @answered_count = @research_recipients.count(&:answered?)

      # 添付ファイルの確認
      @has_answer_files = @research_recipients.any? do |recipient|
        recipient.answered? && recipient.answer&.files&.attached?
      end
    else
      # 自分の回答者情報の取得（添付ファイル関連情報も取得）
      @research_recipient = @research.research_recipients
                                     .includes(answer: { files_attachments: :blob })
                                     .find_by(user_id: current_user.id)

      # 回答者のカウント
      @recipient_count = @research.research_recipients.count
      # 回答者のうち回答済をカウント
      @answered_count = @research.research_recipients.answered.count
    end

    @favorited = current_user.favorites.exists?(
      research_id: @research.id
    )

    # 回答率の計算
    # 0除算の除外の場合、0%とする
    @answer_rate = if @recipient_count.zero?
      0
    else
      (@answered_count.to_f / @recipient_count * 100).round
    end
  end

  def edit
    @user_ids = @research.research_recipients.pluck(:user_id).map(&:to_s)
    @answered_user_ids = @research.research_recipients.answered.pluck(:user_id)
    setup_edit_form
  end

  def update
    set_recipient_ids

    @answered_user_ids = @research.research_recipients.answered.pluck(:user_id)

    # 編集データのDBへの保存前準備
    permitted_params = research_params
    attributes = permitted_params.except(:files)

    # 新規添付ファイルの格納
    new_files = Array(permitted_params[:files]).reject(&:blank?)

    @reselect_files = new_files.present?

    # 編集後情報の格納
    @research.assign_attributes(attributes)

    # 回答者IDの妥当性確認
    unless valid_recipient_ids?
      @research.errors.add(:base, @recipient_error)
      @recipient_error = nil

      render_edit_with_errors
      return
    end

    # 回答済みユーザーの削除防止
    unless (@answered_user_ids.map(&:to_s) - @user_ids).empty?
      @research.errors.add(:base, "回答済みユーザーは削除できません")

      render_edit_with_errors
      return
    end

    # 変更前の"r_status"と"sent_at"を保持
    original_status = @research.r_status
    original_sent_at = @research.sent_at

    # 下書きの送信処理
    if @research.draft? && params[:send].present?
      @research.r_status = :accepting
      @research.sent_at = Time.current
    end

    # 送信時は回答者を必須とする
    if !@research.draft? && @user_ids.empty?

      # リサーチステータスと送信日時を変更前に戻す
      @research.r_status = original_status
      @research.sent_at = original_sent_at

      @research.errors.add(:base, "回答者を1人以上設定してください")

      render_edit_with_errors
      return
    end

    # リサーチと回答者情報を一体として保存
    begin
      Research.transaction do
        # 新規ファイルの添付
        if new_files.present?
          @research.files = @research.files.blobs.to_a + new_files
        end

        @research.save!

        # 未回答、かつ、回答者一覧から削除されたユーザーを削除
        @research.research_recipients.unanswered.where.not(user_id: @user_ids).each do |recipient|
          recipient.destroy!
        end

        # 回答者の再登録、または、新規登録
        @user_ids.each do |user_id|
          @research.research_recipients.find_or_create_by!(user_id: user_id)
        end
      end

    rescue ActiveRecord::RecordInvalid, ActiveRecord::RecordNotDestroyed => e

      errors = e.record == @research ? @research.errors.objects.dup : []

      @research = current_user.researches.find(@research.id)

      # 編集後情報の格納
      @research.assign_attributes(attributes)

      errors.each do |error|
        @research.errors.import(error)
      end

      if e.record != @research
        @research.errors.add(:base, "回答者情報の更新に失敗しました")
      end

      render_edit_with_errors
      return
    end

    # "notice"の処理
    if @research.draft?
      redirect_to research_path(@research),
      notice: "リサーチの下書きを保存しました",
      status: :see_other

    else
      redirect_to research_path(@research),
      notice: "編集したリサーチを送信しました",
      status: :see_other
    end
  end

  def destroy
    if @research.destroy
      redirect_to researches_path,
      notice: "リサーチを削除しました",
      status: :see_other
    else
      redirect_to research_path(@research),
      alert: "リサーチを削除できませんでした",
      status: :see_other
    end
  end

  def complete
    @research = current_user.researches.find(params[:id])

    # 下書きは「リサーチ完了」にできないようにする
    if @research.draft?
      redirect_to research_path(@research),
      alert: "下書きのリサーチは完了できません",
      status: :see_other
      return
    end

    # 再完了の防止
    if @research.completed?
      redirect_to research_path(@research),
      alert: "このリサーチはすでに完了しています",
      status: :see_other
      return
    end

    if @research.update(r_status: :completed)
      redirect_to research_path(@research),
      notice: "リサーチを完了しました",
      status: :see_other
    else
      redirect_to research_path(@research),
      alert: @research.errors.full_messages.join("、"),
      status: :see_other
    end
  end

  private

  # ストロングパラーメーター
  def research_params
    params.require(:research).permit(:title, :body, :deadline, files: [])
  end

  # 新規作成フォームの表示に必要な変数を設定
  def setup_new_form
    @answered_user_ids = []
    @users = User.where(id: @user_ids)
    @user = nil
  end

  # 保存失敗時に新規作成画面を再表示
  def render_new_with_errors
    setup_new_form
    render :new, status: :unprocessable_entity
  end

  # 編集フォームの表示に必要な変数を設定
  def setup_edit_form
    @users = User.where(id: @user_ids)
    @user = nil
  end

  # 保存失敗時に編集画面を再表示
  def render_edit_with_errors
    @answered_user_ids = @research.research_recipients.answered.pluck(:user_id)

    @user_ids = (@user_ids + @answered_user_ids.map(&:to_s)).uniq

    # 編集フォームの表示に必要な変数を設定
    setup_edit_form
    render :edit, status: :unprocessable_entity
  end

  # 詳細画面へのアクセス制限
  def access_permissions
    # 下書きは依頼者のみ閲覧可能
    if @research.draft? && @research.user_id != current_user.id
      raise ActiveRecord::RecordNotFound
    end

    # 該当リサーチの依頼者・回答者以外のアクセスを拒否
    unless @research.user_id == current_user.id ||
      @research.research_recipients.exists?(user_id: current_user.id)
      raise ActiveRecord::RecordNotFound
    end
  end
end
