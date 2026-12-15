require "zip"
class ResearchesController < ApplicationController
  before_action :authenticate_user!
  before_action :set_research, only: [ :show, :edit, :update, :destroy, :remove_file, :download_files ]
  before_action :access_permissions, only: [ :show, :download_files ]
  before_action :owner_permissions, only: [ :edit, :update, :destroy, :remove_file ]

  def new
    @research = Research.new
    @answered_user_ids = []
    @user_ids = []
    @users = []
    @user = nil
  end

  def create
    @user_ids = params.permit(user_ids: [])[:user_ids] || []
    @research = current_user.researches.new(research_params)

    if params[:draft].present? # 下書き保存の場合の処理
      @research.r_status = :draft
    else # 送信の場合の処理
      @research.r_status = :accepting
      @research.sent_at = Time.current
    end

    if @research.save
      @user_ids.each do |user_id|
        @research.research_recipients.create(user_id: user_id)
      end
      redirect_to researches_path
    else
      @users = User.where(id: @user_ids)
      @user = nil
      render :new, status: :unprocessable_entity
    end
  end
  def index
    @role = params[:role].presence || "requester"
    @filter = params[:filter].presence || "all"
    @sort = params[:sort].presence || "created_desc"

    @researches = Research.where(id: current_user.researches.select(:id))
                          .or(Research.where(id: current_user.received_researches.select(:id)))
                          .includes(:user, :research_recipients)

    @research_recipients = current_user.research_recipients.index_by(&:research_id)

    if params[:search].present?
      @researches = @researches.where("title LIKE ? OR body LIKE ?", "%#{params[:search]}%", "%#{params[:search]}%")
    end
    case @role
    when "requester"
      @researches = @researches.where(user_id: current_user.id)
    when "respondent"
      @researches = @researches.where(id: current_user.received_researches.select(:id))
    when "draft"
      @researches = current_user.researches.where(r_status: :draft)
    end

    case @filter
    when "unfinished"
      @researches = @researches.where.not(r_status: :completed)
    when "completed"
      @researches = @researches.where(r_status: :completed)
    end

    case @sort
    when "created_asc"
      @researches = @researches.order(created_at: :asc)
    when "created_desc"
      @researches = @researches.order(created_at: :desc)
    when "deadline_asc"
      @researches = @researches.order(deadline: :asc)
    when "deadline_desc"
      @researches = @researches.order(deadline: :desc)
    end

    @researches = @researches.page(params[:page]).per(3)
  end

  def show
    if @research.user_id == current_user.id
      @research_recipients = @research.research_recipients.includes(:user)
    else
      @research_recipient = @research.research_recipients.find_by(user_id: current_user.id)
    end

    # 回答率の取得
    @recipient_count = @research.research_recipients.count
    @answered_count =@research.research_recipients.answered.count

    @answer_rate = if @recipient_count.zero?
      0
    else
      (@answered_count.to_f / @recipient_count * 100).round
    end

    # 添付ファイルの確認
    @has_answer_files = @research.research_recipients.answered.any? do |recipient|
      recipient.answer&.files&.attached?
    end
  end

  def edit
    @user_ids = @research.research_recipients.pluck(:user_id)
    @users = User.where(id: @user_ids)
    @user = nil
    @answered_user_ids = @research.research_recipients.answered.pluck(:user_id)
  end

  def update
    @user_ids = params.permit(user_ids: [])[:user_ids] || []
    @answered_user_ids = @research.research_recipients.answered.pluck(:user_id)

    # 下書きの送信処理
    if @research.draft? && params[:send].present?
      @research.r_status = :accepting
      @research.sent_at = Time.current
    end

    if @research.update(research_params.except(:files))

      if research_params[:files].present?
        @research.files.attach(research_params[:files].reject(&:blank?))
      end

      @research.research_recipients.where.not(user_id: @user_ids).destroy_all # 回答一覧にないuser_idを削除

      @user_ids.each do |user_id|
        @research.research_recipients.find_or_create_by(user_id: user_id) # 回答者の再登録、または、新規登録
      end

      redirect_to research_path(@research)

    else
      @user_ids = @research.research_recipients.pluck(:user_id)
      @users = User.where(id: @user_ids)
      @user =nil
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @research.destroy
    redirect_to researches_path, notice: "リサーチを削除しました"
  end

  def complete
    @research = current_user.researches.find(params[:id])
    if @research.update(r_status: :completed)
      redirect_to research_path(@research), notice: "リサーチを完了しました"
    else
      redirect_to research_path(@research), alert: @research.errors.full_messages.join("、")
    end
  end

  def search_user
    @research = params[:id].present? ? current_user.researches.find(params[:id]) : Research.new
    @answered_user_ids = @research.research_recipients.answered.pluck(:user_id)

    # 回答者一覧からユーザーを削除しないための処理
    @user_ids = params.permit(user_ids: [])[:user_ids] || []
    @users = User.where(id: @user_ids)

    @user = User.find_by(user_code: params[:user_code]) if params[:user_code].present?

    # 新規作成・編集画面の返り先
    if @research.persisted?
      render :edit
    else
      render :new
    end
  end

  def add_user
    @research = params[:id].present? ? current_user.researches.find(params[:id]) : Research.new
    @answered_user_ids = @research.research_recipients.answered.pluck(:user_id)

    @user_ids = params.permit(user_ids: [])[:user_ids] || []
    @users = User.where(id: @user_ids)
    @user = User.find_by(id: params[:user_id])

    unless @user
      flash.now[:alert] = "ユーザーが見つかりませんでした"
      render @research.persisted? ? :edit : :new
      return
    end

    unless @user_ids.include?(@user.id.to_s)
      @user_ids << @user.id.to_s
    end

    @users = User.where(id: @user_ids)
    render @research.persisted? ? :edit : :new
  end

  def remove_user
    @research = params[:id].present? ? current_user.researches.find(params[:id]) : Research.new
    @answered_user_ids = @research.research_recipients.answered.pluck(:user_id)

    @user_ids = params.permit(user_ids: [])[:user_ids] || []
    @user_id = params[:user_id]

    @user_ids.delete(@user_id) # 指定ユーザーを削除
    @users = User.where(id: @user_ids) # @usersを再定義
    @user = nil

    # 新規作成・編集画面の返り先
    if @research.persisted?
      render :edit
    else
      render :new
    end
  end

  def remove_file
    file = @research.files.find(params[:file_id])
    file.purge

    redirect_to edit_research_path(@research)
  end

  def download_files
    @research = current_user.researches.find(params[:id])
    @recipients = @research.research_recipients.answered

    zip_data = Zip::OutputStream.write_buffer do |zip|
      @recipients.each do |recipient|
        answer = recipient.answer

        next unless answer&.files&.attached?

        answer.files.each do |file|
          zip.put_next_entry("#{recipient.user.id}/#{file.id}_#{file.filename}")
          zip.write(file.download)
        end
      end
    end

    send_data zip_data.string,
      filename: "research_#{@research.id}.zip",
      type: "application/zip",
      disposition: "attachment"
  end

  private
  def research_params
    params.require(:research).permit(:title, :body, :deadline, files: [])
  end

  def set_research
    @research = Research.find(params[:id])
  end

  def access_permissions # 登録ユーザー以外のアクセスを拒否
    if @research.draft? && @research.user_id != current_user.index
      raise ActiveRecord::RecordNotFound
    end

    unless @research.user_id == current_user.id ||
      @research.research_recipients.exists?(user_id: current_user.id)
      raise ActiveRecord::RecordNotFound
    end
  end

  def owner_permissions # 依頼者以外のアクセスを拒否
    unless @research.user_id == current_user.id
      raise ActiveRecord::RecordNotFound
    end
  end


end
