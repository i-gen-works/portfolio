module FileValidatable
  extend ActiveSupport::Concern

  # 1ファイル当たりの容量上限
  MAX_FILE_SIZE = 10.megabytes

  # 添付ファイルの件数上限
  MAX_FILE_COUNT = 5

  # 許可する拡張子とMIMEタイプの組み合わせ
  ALLOWED_FILE_TYPES = {
    ".pdf" => "application/pdf",
    ".docx" => "application/vnd.openxmlformats-officedocument.wordprocessingml.document",
    ".xlsx" => "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
    ".pptx" => "application/vnd.openxmlformats-officedocument.presentationml.presentation",
    ".jpg" => "image/jpeg",
    ".jpeg" => "image/jpeg",
    ".png" => "image/png",
    ".csv" => "text/csv",
    ".txt" => "text/plain"
  }.freeze

  # 共通バリデーションの登録
  included do
    validate :files_size_limit, :files_count_limit, :files_type_limit
  end

  private

  # 添付ファイルの容量制限
  def files_size_limit
    files.each do |file|
      if file.blob.byte_size > MAX_FILE_SIZE
        errors.add(:files, "#{file.filename}は#{MAX_FILE_SIZE / 1.megabyte}MB以下にしてください")
      end
    end
  end

  # 添付ファイルの件数制限
  def files_count_limit
    if files.size > MAX_FILE_COUNT
      errors.add(:files, "は#{MAX_FILE_COUNT}件まで添付できます")
    end
  end

  # 拡張子とMIMEタイプの組み合わせを検証
  def files_type_limit
    files.each do |file|
      extension = File.extname(file.filename.to_s).downcase
      content_type = file.blob.content_type

      unless ALLOWED_FILE_TYPES.key?(extension) &&
             ALLOWED_FILE_TYPES[extension] == content_type
        errors.add(:files, "#{file.filename}は許可されていないファイル形式です")
      end
    end
  end
end
