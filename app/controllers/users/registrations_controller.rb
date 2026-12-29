module Users
  class RegistrationsController < Devise::RegistrationsController
    protected

    # マイページ情報更新後はマイページへ遷移
    def after_update_path_for(resource)
      user_path(resource)
    end
  end
end
