module Users
  class RegistrationsController < Devise::RegistrationsController
    def destroy
      @user = current_user

      current_password = params.dig(:user, :current_password)

      # パスワードの形式確認後削除
      if current_password.is_a?(String) &&
         current_password.present? &&
         @user.valid_password?(current_password)

        super

      else
        @user.errors.add(:current_password, "が正しくありません")

        render "users/user_delete", status: :unprocessable_entity
      end
    end

    protected

    # マイページ情報更新後はマイページへ遷移
    def after_update_path_for(resource)
      user_path(resource)
    end
  end
end
