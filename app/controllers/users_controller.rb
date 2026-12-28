class UsersController < ApplicationController
  before_action :authenticate_user!
  before_action :set_user, only: [ :show, :edit, :update ]

  def show
  end

  def edit
  end

  def update
    if @user.update_with_password(user_params)
      redirect_to user_path(@user),
      notice: "アカウント情報を更新しました",
      status: :see_other
    else
      render :edit, status: :unprocessable_entity
    end
  end

  private

  # ストロングパラメーター
  def user_params
    params.expect(user: [ :name, :email, :current_password ])
  end

  def set_user
    @user = current_user

    # ログインユーザー以外のアクセスを禁止
    unless @user.id.to_s == params[:id]
      raise ActiveRecord::RecordNotFound
    end
  end
end
