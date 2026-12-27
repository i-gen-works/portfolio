module ResearchRecipientForm
  extend ActiveSupport::Concern

  private

  # 回答者IDの取得・正規化
  def set_recipient_ids
    raw_user_ids = params[:user_ids]

    # 不正なパラメータの確認
    @invalid_recipient_params = params.key?(:user_ids) &&
      (!raw_user_ids.is_a?(Array) ||
        !raw_user_ids.all? { |id| id.is_a?(String) })

    # 回答者IDを配列として取得
    @user_ids = params.permit(user_ids: [])[:user_ids] || []

    # 正規化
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

  # 登録済みユーザーの取得
  def set_registered_users
    @registered_users = current_user.contacts
                                    .where.not(id: current_user.id)
                                    .order(:name, id: :desc)
  end

  # グループの取得
  def set_groups
    @groups = current_user.groups.order(:name)
  end
end
