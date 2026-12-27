require "zip"

module Researches
  class AttachmentsController < ApplicationController
    include ResearchAuthorization

    before_action :authenticate_user!
    before_action :set_research
    before_action :owner_permissions
    before_action :editable_permissions, only: [ :remove_file ]

    # 添付ファイルの削除
    def remove_file
      file = @research.files.find(params[:file_id])

      # 添付ファイルの削除
      file.purge

      redirect_to edit_research_path(@research), status: :see_other
    end

    # 回答ファイルの一括ダウンロード
    def download_files
      # 回答済みユーザーと添付ファイル情報の取得
      recipients = @research.research_recipients.answered.includes(answer: { files_attachments: :blob })

      # 添付ファイルが存在しない場合の処理
      unless recipients.any? { |recipient| recipient.answer&.files&.attached? }
        redirect_to research_path(@research), alert: "ダウンロードできるファイルがありません"
        return
      end

      # ZIPファイルの生成
      zip_data = Zip::OutputStream.write_buffer do |zip|
        recipients.each do |recipient|
          answer = recipient.answer

          next unless answer&.files&.attached?

          answer.files.each do |file|
            # ZIPファイル内のパスを設定（回答者ID/ファイルID_ファイル名）
            zip.put_next_entry("#{recipient.user_id}/#{file.id}_#{file.filename}")

            file.download do |chunk|
              zip.write(chunk)
            end
          end
        end
      end

      # ZIPファイルのダウンロード
      send_data zip_data.string,
        filename: "research_#{@research.id}.zip",
        type: "application/zip",
        disposition: "attachment"
    end
  end
end
