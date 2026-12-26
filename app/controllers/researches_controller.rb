require "zip"
class ResearchesController < ApplicationController
  before_action :authenticate_user!

  before_action :set_research,
                only: [ :show, :edit, :update, :destroy, :remove_file, :download_files ]

  before_action :access_permissions, only: [ :show ]

  before_action :owner_permissions,
                only: [ :edit, :update, :destroy, :remove_file, :download_files ]

  before_action :editable_permissions,
                only: [ :edit, :update, :remove_file ]

  before_action :set_recipient_form,
                only: [ :search_user, :add_user, :remove_user, :add_group ]

  before_action :set_registered_users,
                only: [ :new, :create, :edit, :update, :search_user, :add_user, :remove_user, :add_group ]

  before_action :set_groups,
                only: [ :new, :create, :edit, :update, :search_user, :add_user, :remove_user, :add_group ]

  before_action :recipient_form_permissions,
                only: [ :search_user, :add_user, :remove_user, :add_group ]

  def new
    @research = Research.new
    @user_ids = []
    setup_new_form
  end

  def create
    set_recipient_ids

    @research = current_user.researches.new(research_params)

    # "r_status"の処理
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
    @role = %w[requester respondent draft favorite].include?(params[:role]) ?
            params[:role] : "requester" # 初期値：「マイリサーチ」タブ
    @filter = %w[all unfinished completed].include?(params[:filter]) ?
              params[:filter] : "all" # 初期値：「すべてのリサーチ」を表示
    @sort = %w[created_asc created_desc deadline_asc deadline_desc].include?(params[:sort]) ?
            params[:sort] : "created_desc" # 初期値：「作成日が遅い順」に並ぶ

    # 「マイリサーチ」、「下書き以外の回答依頼をされているリサーチ」を"@researches"に格納
    @researches = Research.where(id: current_user.researches.select(:id)) # 「マイリサーチ」の取得
                          .or(
                            Research.where(id: current_user.received_researches.select(:id)) # 「回答依頼をされているリサーチ」の取得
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
    when "requester" # マイリサーチ（下書き以外）
      @researches = @researches.where(user_id: current_user.id)
                               .where.not(r_status: :draft)

    when "respondent" # 下書き以外の回答依頼をされているリサーチ
      @researches = @researches.where(id: current_user.received_researches.select(:id))
                               .where.not(r_status: :draft)

    when "draft" # 自分が作成した下書き
      @researches = @researches.where(user_id: current_user.id, r_status: :draft)

    when "favorite"
      @researches = @researches.where(
        id: current_user.favorites.select(:research_id)
      ).where.not(r_status: :draft)
    end

    # フィルターの表示条件
    case @filter
    when "unfinished" # 未了のリサーチ
      @researches = @researches.where.not(r_status: :completed)

    when "completed" # 完了のリサーチ
      @researches = @researches.where(r_status: :completed)
    end

    # ソートの表示条件
    case @sort
    when "created_asc" # 作成日の早い順
      @researches = @researches.order(created_at: :asc)

    when "created_desc" # 作成日の遅い順
      @researches = @researches.order(created_at: :desc)

    when "deadline_asc" # 回答期限の早い順
      @researches = @researches.order(deadline: :asc)

    when "deadline_desc" # 回答期限の遅い順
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

      @recipient_count = @research_recipients.length # 回答者のカウント
      @answered_count = @research_recipients.count(&:answered?) # 回答者のうち回答済をカウント

      # 添付ファイルの確認
      @has_answer_files = @research_recipients.any? do |recipient|
        recipient.answered? && recipient.answer&.files&.attached?
      end
    else
      # 自分の回答者情報の取得（添付ファイル関連情報も取得）
      @research_recipient = @research.research_recipients
                                     .includes(answer: { files_attachments: :blob })
                                     .find_by(user_id: current_user.id)

      @recipient_count = @research.research_recipients.count # 回答者のカウント
      @answered_count = @research.research_recipients.answered.count # 回答者のうち回答済をカウント
    end

    @favorited = current_user.favorites.exists?(
      research_id: @research.id
    )

    # 回答率の計算
    @answer_rate = if @recipient_count.zero? # 0除算の除外の場合、0%とする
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
    new_files = Array(permitted_params[:files]).reject(&:blank?) # 新規添付ファイルの格納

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
      # "r_status"と"sent_at"を変更前に戻す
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

  # 回答者の検索
  def search_user
    # 正しくない"User.id"が含まれている場合は処理終了
    unless valid_recipient_ids?
      render_recipient_form(status: :unprocessable_entity)
      return
    end

    # 回答者の格納
    user_code = params[:user_code]

    if user_code.is_a?(String) && user_code.present?
      @user = User.find_by(user_code: user_code)

      # 依頼者自身の回答者設定を禁止
      if @user == current_user
        @user = nil
        @recipient_error = "依頼者自身を回答者に設定することはできません"

        render_recipient_form(status: :unprocessable_entity)
        return
      end
    end

    render_recipient_form
  end

  # 回答者の追加処理
  def add_user
    # 正しくない"User.id"が含まれている場合は処理終了
    unless valid_recipient_ids?
      render_recipient_form(status: :unprocessable_entity)
      return
    end

    user_id = params[:user_id]

    # 正しくない"user_id"が含まれている場合は処理終了
    unless valid_id?(user_id)
      @recipient_error = "無効なユーザーIDです"

      render_recipient_form(status: :unprocessable_entity)
      return
    end

    # 回答者の取得
    @user = User.find_by(id: user_id)

    # 回答者がヒットしない場合の処理
    unless @user
      @recipient_error = "ユーザーが見つかりませんでした"

      render_recipient_form(status: :unprocessable_entity)
      return
    end

    # 依頼者自身の回答者設定を禁止
    if @user == current_user
      @user = nil
      @recipient_error = "依頼者自身を回答者に設定することはできません"

      render_recipient_form(status: :unprocessable_entity)
      return
    end

    # 重複防止
    unless @user_ids.include?(@user.id.to_s)
      @user_ids << @user.id.to_s
    end

    render_recipient_form
  end

  def add_group
    unless valid_recipient_ids?
      render_recipient_form(status: :unprocessable_entity)
      return
    end

    group_id = params[:group_id]

    unless valid_id?(group_id)
      @recipient_error = "無効なグループIDです"

      render_recipient_form(status: :unprocessable_entity)
      return
    end

    group = current_user.groups.find_by(id: group_id)

    unless group
      @recipient_error = "グループが見つかりませんでした"

      render_recipient_form(status: :unprocessable_entity)
      return
    end

    group_user_ids = group.user_contacts.pluck(:contact_id).map(&:to_s)

    if group_user_ids.empty?
      @recipient_error = "グループにユーザーが登録されていません"

      render_recipient_form(status: :unprocessable_entity)
      return
    end

    # 依頼者自身を除外
    group_user_ids.delete(current_user.id.to_s)

    if group_user_ids.empty?
      @recipient_error = "グループに追加可能なユーザーがいません"

      render_recipient_form(status: :unprocessable_entity)
      return
    end

    @user_ids = (@user_ids + @answered_user_ids.map(&:to_s)).uniq

    new_user_ids = group_user_ids - @user_ids

    if new_user_ids.empty?
      @recipient_error = "グループのユーザーは全員追加済みです"

      render_recipient_form(status: :unprocessable_entity)
      return
    end

    @user_ids = (@user_ids + new_user_ids).uniq

    render_recipient_form
  end

  # 回答者の除外処理
  def remove_user
    # 正しくない"User.id"が含まれている場合は処理終了
    unless valid_recipient_ids?
      render_recipient_form(status: :unprocessable_entity)
      return
    end

    user_id = params[:user_id]

    # 正しくない"user_id"が含まれている場合は処理終了
    unless valid_id?(user_id)
      @recipient_error = "無効なユーザーIDです"

      render_recipient_form(status: :unprocessable_entity)
      return
    end

    # 回答済みユーザーの削除防止
    if @answered_user_ids.include?(user_id.to_i)
      @recipient_error = "回答済みユーザーは削除できません"

      render_recipient_form(status: :unprocessable_entity)
      return
    end

    # 回答者一覧から除外
    @user_ids.delete(user_id)

    render_recipient_form
  end

  # 添付ファイルの削除
  def remove_file
    file = @research.files.find(params[:file_id])
    file.purge

    redirect_to edit_research_path(@research), status: :see_other
  end

  # 回答ファイルの一括ダウンロード
  def download_files
    # 回答済みユーザーと添付ファイル情報の取得
    recipients = @research.research_recipients.answered.includes(answer: { files_attachments: :blob })

    unless recipients.any? { |recipient| recipient.answer&.files&.attached? }
      redirect_to research_path(@research), alert: "ダウンロードできる添付ファイルがありません"
      return
    end

    # ZIPファイルの生成
    zip_data = Zip::OutputStream.write_buffer do |zip|
      recipients.each do |recipient|
        answer = recipient.answer

        next unless answer&.files&.attached?

        answer.files.each do |file|
          zip.put_next_entry("#{recipient.user_id}/#{file.id}_#{file.filename}")

          file.download do |chunk|
            zip.write(chunk)
          end
        end
      end
    end

    # ZIPファイルのダウンロード
    send_data zip_data.string,
      filename: "research_#{@research.id}.zip",
      type: "application/zip",
      disposition: "attachment"
  end

  private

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

  # 回答者IDの取得と不正なパラメータの確認
  def set_recipient_ids
    raw_user_ids = params[:user_ids]

    # 不正なパラメータの確認
    @invalid_recipient_params = params.key?(:user_ids) &&
      (!raw_user_ids.is_a?(Array) ||
        !raw_user_ids.all? { |id| id.is_a?(String) })

    @user_ids = params.permit(user_ids: [])[:user_ids] || []
    @user_ids = @user_ids.map(&:to_s).reject(&:blank?).uniq
  end

  # 回答者IDの妥当性確認
  def valid_recipient_ids?
    valid_ids = User.where(
      id: @user_ids.select { |id| valid_id?(id) }
    ).pluck(:id).map(&:to_s)

    # 依頼者自身が回答者に含まれているか確認
    includes_requester = valid_ids.include?(current_user.id.to_s)

    # 依頼者自身を除外
    valid_ids.delete(current_user.id.to_s)

    # 依頼者自身の回答者設定を禁止
    if includes_requester
      @user_ids = valid_ids
      @recipient_error = "依頼者自身を回答者に設定することはできません"

      return false
    end

    # 回答者IDの妥当性確認
    if @invalid_recipient_params || (@user_ids - valid_ids).present?
      @user_ids = valid_ids

      @recipient_error = "無効な回答者が含まれています"
      return false
    end

    true
  end

  # 回答者検索、追加、除外後の返り先
  def render_recipient_form(status: :ok)
    @user_ids = (@user_ids + @answered_user_ids.map(&:to_s)).uniq

    @users = User.where(id: @user_ids)

    render @research.persisted? ? :edit : :new, formats: [ :html ], status: status
  end

  # before_actionの処理
  # リサーチの取得
  def set_research
    if action_name == "show" # "show"アクションの場合のみ、添付ファイル情報も一括取得
      @research = Research.includes(files_attachments: :blob).find(params[:id])
    else
      @research = Research.find(params[:id])
    end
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

  # 依頼者以外のアクセスを拒否
  def owner_permissions
    unless @research.user_id == current_user.id
      raise ActiveRecord::RecordNotFound
    end
  end

  # 編集不可（リサーチ完了、回答期限超過）の設定
  def editable_permissions
    return if @research.draft?

    if @research.completed? || @research.deadline <= Time.current
      redirect_to research_path(@research), alert: "このリサーチは編集できません", status: :see_other
    end
  end

  # 初期化処理
  def set_recipient_form
    # 初期化
    @research = if params.key?(:id)
      unless valid_id?(params[:id])
        raise ActiveRecord::RecordNotFound
      end

      current_user.researches.find(params[:id])
    else
      Research.new
    end

    # 回答済みユーザーの配列作成
    @answered_user_ids = @research.research_recipients.answered.pluck(:user_id)

    set_recipient_ids

    @user = nil
  end

  # 完了、期限超過後の回答者変更を禁止
  def recipient_form_permissions
    return if @research.new_record? || @research.draft?

    if @research.completed? || @research.deadline <= Time.current
      @recipient_error = "このリサーチは編集できません"
      @recipient_form_disabled = true

      @user_ids = @research.research_recipients.pluck(:user_id).map(&:to_s)

      render_recipient_form(status: :forbidden)
    end
  end

  # 登録済みユーザーの取得
  def set_registered_users
    @registered_users = current_user.contacts
                                    .where.not(id: current_user.id)
                                    .order(:name, id: :desc)
  end

  def set_groups
    @groups = current_user.groups.order(:name)
  end
end
