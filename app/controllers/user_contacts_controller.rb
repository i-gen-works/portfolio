class UserContactsController < ApplicationController
  before_action :authenticate_user!
  before_action :set_user_contacts, only: [ :index, :search ]

  def index
  end

  def create
    unless valid_id?(params[:contact_id])
      raise ActiveRecord::RecordNotFound
    end

    @user = User.find_by(id: params[:contact_id])

    unless @user
      redirect_to user_contacts_path,
      alert: "該当するユーザーが見つかりませんでした",
      status: :see_other
      return
    end

    @user_contact = current_user.user_contacts.new(contact: @user)

    if @user_contact.save
      redirect_to user_contacts_path,
      notice: "ユーザーを登録しました",
      status: :see_other
    else
      redirect_to user_contacts_path,
      alert: @user_contact.errors.full_messages.join("、"),
      status: :see_other
    end

  rescue ActiveRecord::RecordNotUnique
    redirect_to user_contacts_path,
    alert: "すでに登録済みのユーザーです",
    status: :see_other
  end

  def destroy
    unless valid_id?(params[:id])
      raise ActiveRecord::RecordNotFound
    end

    @user_contact = current_user.user_contacts.find_by(id: params[:id])

    unless @user_contact
      redirect_to user_contacts_path,
      alert: "登録情報が見つかりませんでした",
      status: :see_other
      return
    end

    if @user_contact.destroy
      redirect_to user_contacts_path,
      notice: "登録を解除しました",
      status: :see_other
    else
      redirect_to user_contacts_path,
      alert: "登録解除に失敗しました",
      status: :see_other
    end
  end

  # ユーザーの検索
  def search
    unless params[:user_code].is_a?(String)
      redirect_to user_contacts_path,
      alert: "ユーザーコードが無効です"
      return
    end

    @user_code = params[:user_code].strip

    if @user_code.present?
      @user = User.find_by(user_code: @user_code)
    end

    render :index
  end

  private

  # 登録ユーザー情報の取得
  def set_user_contacts
    @user_contacts = current_user.user_contacts
                    .includes(:contact)
                    .order(created_at: :desc, id: :desc)
  end
end
