module Researches
  class RecipientsController < ApplicationController
    include ResearchRecipientForm

    before_action :authenticate_user!
    before_action :set_recipient_form
    before_action :set_registered_users
    before_action :set_groups
    before_action :recipient_form_permissions

    # 回答者の検索
    def search_user
      # 不正な回答者IDの確認
      unless valid_recipient_ids?
        render_recipient_form(status: :unprocessable_entity)
        return
      end

      user_code = params[:user_code]

      # 回答者の検索
      if user_code.is_a?(String) && user_code.present?
        @user = User.find_by(user_code: user_code)

        # 依頼者自身の回答者設定を禁止
        if @user == current_user
          @user = nil
          @recipient_error = "依頼者自身を回答者に設定することはできません"

          render_recipient_form(status: :unprocessable_entity)
          return
        end
      end

      render_recipient_form
    end

    # 回答者の追加処理
    def add_user
      # 不正な回答者IDの確認
      unless valid_recipient_ids?
        render_recipient_form(status: :unprocessable_entity)
        return
      end

      user_id = params[:user_id]

      # 不正な回答者IDの確認
      unless valid_id?(user_id)
        @recipient_error = "無効なユーザーIDです"

        render_recipient_form(status: :unprocessable_entity)
        return
      end

      # 回答者の取得
      @user = User.find_by(id: user_id)

      # 回答者が見つからない場合の処理
      unless @user
        @recipient_error = "ユーザーが見つかりませんでした"

        render_recipient_form(status: :unprocessable_entity)
        return
      end

      # 依頼者自身の回答者設定を禁止
      if @user == current_user
        @user = nil
        @recipient_error = "依頼者自身を回答者に設定することはできません"

        render_recipient_form(status: :unprocessable_entity)
        return
      end

      # 回答者IDの重複防止
      unless @user_ids.include?(@user.id.to_s)
        @user_ids << @user.id.to_s
      end

      render_recipient_form
    end

    # グループの追加処理
    def add_group
      # 不正な回答者IDの確認
      unless valid_recipient_ids?
        render_recipient_form(status: :unprocessable_entity)
        return
      end

      group_id = params[:group_id]

      # 不正なグループIDの確認
      unless valid_id?(group_id)
        @recipient_error = "無効なグループIDです"

        render_recipient_form(status: :unprocessable_entity)
        return
      end

      # グループの取得
      group = current_user.groups.find_by(id: group_id)

      # グループが見つからない場合の処理
      unless group
        @recipient_error = "グループが見つかりませんでした"

        render_recipient_form(status: :unprocessable_entity)
        return
      end

      # グループに登録されているユーザーIDの取得
      group_user_ids = group.user_contacts.pluck(:contact_id).map(&:to_s)

      # グループにユーザーが登録されていない場合の処理
      if group_user_ids.empty?
        @recipient_error = "グループにユーザーが登録されていません"

        render_recipient_form(status: :unprocessable_entity)
        return
      end

      # 依頼者自身を除外
      group_user_ids.delete(current_user.id.to_s)

      # 追加可能なユーザーがいない場合の処理
      if group_user_ids.empty?
        @recipient_error = "グループに追加可能なユーザーがいません"

        render_recipient_form(status: :unprocessable_entity)
        return
      end

      # 回答者IDの取得と重複防止
      @user_ids = (@user_ids + @answered_user_ids.map(&:to_s)).uniq

      # 新しい回答者IDの絞り込み
      new_user_ids = group_user_ids - @user_ids

      # 新しい回答者IDが存在しない場合の処理
      if new_user_ids.empty?
        @recipient_error = "グループのユーザーは全員追加済みです"

        render_recipient_form(status: :unprocessable_entity)
        return
      end

      # 既存の回答者IDに追加した回答者を加えて重複防止
      @user_ids = (@user_ids + new_user_ids).uniq

      render_recipient_form
    end

    # 回答者の削除処理
    def remove_user
      # 不正な回答者IDの確認
      unless valid_recipient_ids?
        render_recipient_form(status: :unprocessable_entity)
        return
      end

      user_id = params[:user_id]

      # 不正なユーザーIDの確認
      unless valid_id?(user_id)
        @recipient_error = "無効なユーザーIDです"

        render_recipient_form(status: :unprocessable_entity)
        return
      end

      # 回答済ユーザーの削除防止
      if @answered_user_ids.include?(user_id.to_i)
        @recipient_error = "回答済みユーザーは削除できません"

        render_recipient_form(status: :unprocessable_entity)
        return
      end

      # 回答者一覧から除外
      @user_ids.delete(user_id)

      render_recipient_form
    end

    private

    # 回答者設定画面の再描画
    def render_recipient_form(status: :ok)
      # 回答者IDの取得と重複防止
      @user_ids = (@user_ids + @answered_user_ids.map(&:to_s)).uniq

      @users = User.where(id: @user_ids)

      # 新規作成・編集画面で再描画を切替
      render @research.persisted? ? "researches/edit" : "researches/new",
             formats: [ :html ],
             status: status
    end

    # 回答者設定に必要な初期化処理
    def set_recipient_form
      # 新規作成画面と編集画面でリサーチの取得を切替
      @research = if params.key?(:id)
        unless valid_id?(params[:id])
          raise ActiveRecord::RecordNotFound
        end

        current_user.researches.find(params[:id])

      else
        Research.new
      end

      # 回答済ユーザーの取得
      @answered_user_ids = @research.research_recipients.answered.pluck(:user_id)

      set_recipient_ids

      @user = nil
    end

    # 回答者設定のアクセス制限
    def recipient_form_permissions
      return if @research.new_record? || @research.draft?

      # リサーチ完了または期限超過の場合、回答者設定を禁止
      if @research.completed? || @research.deadline <= Time.current
        @recipient_error = "このリサーチは編集できません"
        @recipient_form_disabled = true

        @user_ids = @research.research_recipients.pluck(:user_id).map(&:to_s)

        render_recipient_form(status: :forbidden)
      end
    end
  end
end
