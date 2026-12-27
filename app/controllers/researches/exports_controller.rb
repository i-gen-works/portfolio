require "csv"

module Researches
  class ExportsController < ApplicationController
    include ResearchAuthorization

    before_action :authenticate_user!
    before_action :set_research
    before_action :owner_permissions
    before_action :exportable_permissions

    # CSVのヘッダー
    CSV_HEADERS = [
      "リサーチID",
      "リサーチ名",
      "ユーザー名",
      "ユーザーコード",
      "回答状況",
      "回答内容",
      "回答日時",
      "回答確認日時",
      "添付ファイル数",
      "添付ファイル名"
    ].freeze

    # CSVの日時フォーマット
    CSV_DATETIME_FORMAT = "%Y/%m/%d %H:%M:%S".freeze

    def export_csv
      # 回答日時の昇順で取得（未回答者は末尾、同日時の場合はユーザーIDの昇順）
      recipients = @research.research_recipients
                            .preload(:user, answer: { files_attachments: :blob })
                            .joins(:user)
                            .left_joins(:answer)
                            .order(Arel.sql("answers.created_at ASC NULLS LAST"))
                            .order(users: { id: :asc })

      csv_data = CSV.generate(row_sep: "\r\n") do |csv|
        # CSVのヘッダー行を追加
        csv << CSV_HEADERS

        # CSVの各行にデータを追加
        recipients.each do |recipient|
          user = recipient.user
          answer = recipient.answer
          files = answer&.files.to_a

          csv << [
            @research.id,
            sanitize_csv_value(@research.title),
            sanitize_csv_value(user.name),
            sanitize_csv_value(user.user_code),
            recipient.rr_status_japanese,
            sanitize_csv_value(answer&.content),
            answer&.created_at&.strftime(CSV_DATETIME_FORMAT),
            answer&.confirmed_at&.strftime(CSV_DATETIME_FORMAT),
            files.size,
            sanitize_csv_value(files.map { |file| file.filename.to_s }.join("\n").presence)
          ]
        end
      end

      # CSVファイルのダウンロード
      response.headers["Cache-Control"] = "no-store"

      # Excelでの文字化け対策としてUTF-8のBOMを付加
      send_data "\uFEFF" + csv_data,
                filename: "research_#{@research.id}.csv",
                type: "text/csv; charset=utf-8",
                disposition: "attachment"
    end

    private

    # CSVインジェクション対策（数式として解釈されるリスクを軽減）
    def sanitize_csv_value(value)
      return value unless value.is_a?(String)

      if value.match?(/\A(?:[[:space:]]*[=+\-@＝＋－＠]|[\t\r\n])/)
        "'#{value}"
      else
        value
      end
    end

    # 下書きの出力を禁止
    def exportable_permissions
      if @research.draft?
        redirect_to research_path(@research),
                    alert: "下書きのリサーチは出力できません"
      end
    end
  end
end
