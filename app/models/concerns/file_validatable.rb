module FileValidatable
  extend ActiveSupport::Concern

  included do
    validate :files_size_limit, :files_count_limit, :files_type_limit
  end

  private

  # 添付ファイルの容量制限
  def files_size_limit
    files.each do |file|
      if file.blob.byte_size > 10.megabytes
        errors.add(:files, "#{file.filename}は10MB以下にしてください")
      end
    end
  end

  # 添付ファイルの件数制限
  def files_count_limit
    if files.size > 5
      errors.add(:files, "は5件まで添付できます")
    end
  end

  # 添付ファイル形式の制限
  def files_type_limit
    allowed_types = {
      ".pdf" => "application/pdf",
      ".docx" => "application/vnd.openxmlformats-officedocument.wordprocessingml.document",
      ".xlsx" => "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
      ".pptx" => "application/vnd.openxmlformats-officedocument.presentationml.presentation",
      ".jpg" => "image/jpeg",
      ".jpeg" => "image/jpeg",
      ".png" => "image/png",
      ".csv" => "text/csv",
      ".txt" => "text/plain"
    }

    files.each do |file|
      extension = File.extname(file.filename.to_s).downcase
      content_type = file.blob.content_type

      unless allowed_types.key?(extension) &&
             allowed_types[extension] == content_type
        errors.add(:files, "#{file.filename}は許可されていないファイル形式です")
      end
    end
  end
end
