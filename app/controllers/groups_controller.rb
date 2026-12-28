class GroupsController < ApplicationController
  before_action :authenticate_user!
  before_action :set_group, only: [ :edit, :update, :destroy ]
  before_action :set_user_contacts, only: [ :new, :create, :edit, :update ]

  def index
    # 自分が作成したグループと所属メンバーの情報を一括取得
    @groups = current_user.groups
                          .includes(user_contacts: :contact)
                          .order(created_at: :desc, id: :desc)
  end

  def new
    @group = current_user.groups.new
    @user_contact_ids = []
  end

  def create
    @group = current_user.groups.new(group_params)

    # グループメンバーIDの妥当性確認
    unless valid_user_contact_ids?
      render :new, status: :unprocessable_entity
      return
    end

    # グループとメンバー情報を一体として保存
    Group.transaction do
      @group.save!

      # グループメンバーの保存
      @user_contact_ids.each do |user_contact_id|
        @group.group_members.create!(
          user_contact_id: user_contact_id
        )
      end
    end

    redirect_to groups_path,
                notice: "グループを作成しました",
                status: :see_other

  # バリデーションエラー発生時の処理
  rescue ActiveRecord::RecordInvalid => e
    unless e.record.equal?(@group)
      e.record.errors.full_messages.each do |message|
        @group.errors.add(:base, message)
      end
    end

    render :new, status: :unprocessable_entity

  # 一意制約違反発生時の処理
  rescue ActiveRecord::RecordNotUnique
    @group.errors.add(:base, "グループ名またはメンバーが重複しています")
    render :new, status: :unprocessable_entity

  # 外部キー制約違反発生時の処理
  rescue ActiveRecord::InvalidForeignKey
    @group.errors.add(:base, "登録情報が変更されました。メンバーを確認してください")
    render :new, status: :unprocessable_entity
  end

  def edit
    @user_contact_ids = @group.group_members
                              .pluck(:user_contact_id)
                              .map(&:to_s)
  end

  def update
    # 編集後のグループ情報を保存前に設定
    @group.assign_attributes(group_params)

    # グループメンバーIDの妥当性確認
    unless valid_user_contact_ids?
      render :edit, status: :unprocessable_entity
      return
    end

    # グループとメンバー情報を一体として保存
    Group.transaction do
      @group.save!

      # メンバーから除外されたユーザーの削除
      @group.group_members
            .where.not(user_contact_id: @user_contact_ids)
            .each do |group_member|
        group_member.destroy!
      end

      # 既存メンバーの維持と新規メンバーの追加
      @user_contact_ids.each do |user_contact_id|
        @group.group_members.find_or_create_by!(
          user_contact_id: user_contact_id
        )
      end
    end

    redirect_to groups_path,
                notice: "グループを更新しました",
                status: :see_other

  # バリデーションエラー発生時の処理
  rescue ActiveRecord::RecordInvalid => e
    unless e.record.equal?(@group)
      e.record.errors.full_messages.each do |message|
        @group.errors.add(:base, message)
      end
    end

    render :edit, status: :unprocessable_entity

  # メンバー削除失敗時の処理
  rescue ActiveRecord::RecordNotDestroyed => e
    e.record.errors.full_messages.each do |message|
      @group.errors.add(:base, message)
    end

    @group.errors.add(:base, "メンバーの削除に失敗しました")
    render :edit, status: :unprocessable_entity

  # 一意制約違反発生時の処理
  rescue ActiveRecord::RecordNotUnique
    @group.errors.add(:base, "グループ名またはメンバーが重複しています")
    render :edit, status: :unprocessable_entity

  # 外部キー制約違反発生時の処理
  rescue ActiveRecord::InvalidForeignKey
    @group.errors.add(:base, "登録情報が変更されました。メンバーを確認してください")
    render :edit, status: :unprocessable_entity
  end

  def destroy
    if @group.destroy
      redirect_to groups_path,
                  notice: "グループを削除しました",
                  status: :see_other
    else
      redirect_to groups_path,
                  alert: "グループの削除に失敗しました",
                  status: :see_other
    end

  # 外部キー制約違反発生時の処理
  rescue ActiveRecord::InvalidForeignKey
    redirect_to groups_path,
                alert: "関連情報が存在するため、グループを削除できませんでした",
                status: :see_other
  end

  private

  # ストロングパラメーター
  def group_params
    params.require(:group).permit(:name)
  end

  # 操作対象グループの取得
  def set_group
    # グループIDの形式確認
    unless valid_id?(params[:id])
      raise ActiveRecord::RecordNotFound
    end

    # 他ユーザーの作成したグループへのアクセス禁止
    @group = current_user.groups.find(params[:id])
  end

  # グループメンバーとして設定可能な登録ユーザーの取得
  def set_user_contacts
    @user_contacts = current_user.user_contacts
                                 .includes(:contact)
                                 .order(created_at: :desc, id: :desc)
  end

  # グループメンバーIDの妥当性確認
  def valid_user_contact_ids?
    raw_ids = params[:user_contact_ids]
    @user_contact_ids = []

    unless raw_ids.is_a?(Array) &&
           raw_ids.all? { |id| id.is_a?(String) }
      @group.errors.add(:base, "メンバーの指定が無効です")
      return false
    end

    requested_ids = raw_ids.reject(&:empty?).uniq

    formatted_ids = requested_ids.select { |id| valid_id?(id) }

    @user_contact_ids = current_user.user_contacts
                                    .where(id: formatted_ids)
                                    .pluck(:id)
                                    .map(&:to_s)

    unless requested_ids.sort == @user_contact_ids.sort
      @group.errors.add(:base, "無効なメンバーが含まれています")
      return false
    end

    true
  end
end
