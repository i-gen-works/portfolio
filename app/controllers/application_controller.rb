class ApplicationController < ActionController::Base
  helper_method :new_arrival_count
  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  # Changes to the importmap will invalidate the etag for HTML responses
  stale_when_importmap_changes

  before_action :configure_permitted_parameters, if: :devise_controller?

  protected

  def configure_permitted_parameters
    devise_parameter_sanitizer.permit(:sign_up, keys: [ :name, :user_code ])
  end

  # ログイン後はリサーチ一覧ページへ遷移
  def after_sign_in_path_for(_resource)
    researches_path
  end

  # ログアウト後はトップページへ遷移
  def after_sign_out_path_for(_resource)
    root_path
  end

  private

  # 個別の"ID"の形式確認
  def valid_id?(id)
    id.is_a?(String) && id.match?(/\A[1-9][0-9]*\z/)
  end

  def new_arrival_count
    return 0 unless user_signed_in?

    @new_arrival_count ||= current_user
                           .research_recipients
                           .new_arrivals
                           .count
  end
end
