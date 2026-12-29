class UsersController < ApplicationController
  before_action :authenticate_user!

  def show
    @user = current_user

    # ログインユーザー以外のアクセスを禁止
    unless @user.id.to_s == params[:id]
      raise ActiveRecord::RecordNotFound
    end
  end
end
