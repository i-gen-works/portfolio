module ResearchAuthorization
  extend ActiveSupport::Concern

  private

  # リサーチの取得
  def set_research
    # "show"アクションの場合のみ、添付ファイル情報も一括取得
    if action_name == "show"
      @research = Research.includes(files_attachments: :blob).find(params[:id])
    else
      @research = Research.find(params[:id])
    end
  end

  # 依頼者以外のアクセスを拒否
  def owner_permissions
    unless @research.user_id == current_user.id
      raise ActiveRecord::RecordNotFound
    end
  end

  # リサーチの編集権限を確認
  def editable_permissions
    return if @research.draft?

    # リサーチ完了または期限超過の場合は編集不可
    if @research.completed? || @research.deadline <= Time.current
      redirect_to research_path(@research),
                  alert: "このリサーチは編集できません",
                  status: :see_other
    end
  end
end
