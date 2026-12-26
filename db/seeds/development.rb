
require "active_support/testing/time_helpers"
require "stringio"

module DevelopmentSeeds
  extend ActiveSupport::Testing::TimeHelpers

  # 生成件数
  USER_COUNT = 20
  RESEARCH_COUNT = 100
  RECIPIENT_COUNT = 400
  ANSWER_COUNT = 200
  FAVORITE_COUNT = 100
  CONTACT_COUNT = 100
  GROUP_COUNT = 20
  GROUP_MEMBER_COUNT = 60
  ATTACHMENT_COUNT = 30

  # 添付ファイルの格納先
  FILE_DIRECTORY = Rails.root.join("db/seeds/files")

  # 検証用添付ファイル
  SAMPLE_FILES = {
    "sample.pdf" => "application/pdf",
    "sample.docx" => "application/vnd.openxmlformats-officedocument.wordprocessingml.document",
    "sample.xlsx" => "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
    "sample.pptx" => "application/vnd.openxmlformats-officedocument.presentationml.presentation",
    "sample.jpg" => "image/jpeg",
    "sample.png" => "image/png",
    "sample.csv" => "text/csv",
    "sample.txt" => "text/plain"
  }.freeze

  # リサーチのテーマ
  RESEARCH_TOPICS = [
    "業務改善",
    "職場環境",
    "研修計画",
    "情報共有",
    "システム導入",
    "資料作成",
    "業務効率化",
    "顧客対応",
    "会議運営",
    "年間計画"
  ].freeze

  # 回答内容
  ANSWER_CONTENTS = [
    "提案内容に賛成します。",
    "現状の運用を継続することが望ましいと考えます。",
    "一部修正したうえで実施することを提案します。",
    "関係者との調整が必要だと考えます。",
    "特に意見はありません。"
  ].freeze

  # リサーチの生成構成
  RESEARCH_PLANS = [
    [:requester, :draft, 5],
    [:requester, :accepting, 15],
    [:requester, :overdue, 10],
    [:requester, :completed, 10],
    [:respondent, :accepting, 15],
    [:respondent, :overdue, 10],
    [:respondent, :completed, 10],
    [:other, :draft, 10],
    [:other, :accepting, 5],
    [:other, :overdue, 5],
    [:other, :completed, 5]
  ].freeze

  class << self
    # 検証データの生成
    def run
      ensure_development_environment!
      ensure_empty_database!
      ensure_sample_files!

      password = ENV.fetch("SEED_PASSWORD")
      now = Time.current.change(usec: 0)

      ApplicationRecord.transaction do
        users = create_users(password, now)
        researches = create_researches(users, now)

        create_user_contacts(users)
        create_groups(users)
        create_favorites(researches, users.first)
        create_attachments(researches)

        verify_counts!
        verify_integrity!
      end

      verify_attachment_files!

      puts
      puts "検証データの生成が完了しました。"
    end

    private

    # 実行環境の確認
    def ensure_development_environment!
      unless Rails.env.development?
        raise "開発環境専用です。"
      end

      unless ENV["GENERATE_DEVELOPMENT_SEEDS"] == "1"
        raise "検証データの生成が許可されていません。"
      end

      database = ActiveRecord::Base.connection_db_config.database
      expected_database = Rails.root.join("storage/development.sqlite3")

      unless File.expand_path(database) == expected_database.to_s
        raise "データベースの保存先が一致しません。"
      end

      unless Rails.application.config.active_storage.service == :local
        raise "Active Storageの保存先がlocalではありません。"
      end
    end

    # 既存データへの追加登録を防止
    def ensure_empty_database!
      models = [
        User,
        Research,
        ResearchRecipient,
        Answer,
        Favorite,
        UserContact,
        Group,
        GroupMember,
        ActiveStorage::Attachment,
        ActiveStorage::Blob,
        ActiveStorage::VariantRecord
      ]

      if models.any?(&:exists?)
        raise "既存データが存在するため生成を中止しました。"
      end
    end

    # 添付ファイルの事前確認
    def ensure_sample_files!
      SAMPLE_FILES.each do |filename, expected_content_type|
        path = FILE_DIRECTORY.join(filename)

        unless path.file? && path.readable?
          raise "添付ファイルが見つかりません: #{filename}"
        end

        unless path.size.positive? && path.size <= 10.megabytes
          raise "添付ファイルの容量が不正です: #{filename}"
        end

        File.open(path, "rb") do |file|
          content_type = Marcel::MimeType.for(
            file,
            name: filename
          )

          unless content_type == expected_content_type
            raise "添付ファイルの形式が不正です: #{filename}"
          end
        end
      end
    end

    # ユーザーの生成
    def create_users(password, now)
      users = []

      travel_to(now - 30.days) do
        USER_COUNT.times do |index|
          number = format("%02d", index + 1)

          users << User.create!(
            name: "検証ユーザー#{number}",
            user_code: format("TEST%04d", index + 1),
            email: "user#{number}@example.test",
            password: password,
            password_confirmation: password
          )
        end
      end

      users
    end

    # リサーチの生成
    def create_researches(users, now)
      researches = []
      sent_index = 0

      RESEARCH_PLANS.each do |role, state, count|
        count.times do
          index = researches.size

          research = create_research(
            users,
            now,
            index,
            sent_index,
            role,
            state
          )

          researches << research
          sent_index += 1 unless state == :draft
        end
      end

      researches
    end

    # 個別リサーチの生成
    def create_research(users, now, index, sent_index, role, state)
      owner = if role == :requester
        users.first
      else
        users[1 + index % 18]
      end

      created_at = now - (1 + index % 14).days
      topic = RESEARCH_TOPICS[index % RESEARCH_TOPICS.size]

      deadline = if state == :overdue
        created_at + 12.hours
      else
        now + (1 + index % 14).days
      end

      research = nil
      recipients = []

      # リサーチ・回答者の登録
      travel_to(created_at) do
        research = Research.create!(
          user: owner,
          title: research_title(index, topic),
          body: research_body(index, topic),
          deadline: state == :draft ? nil : deadline,
          sent_at: state == :draft ? nil : Time.current,
          r_status: state == :draft ? :draft : :accepting
        )

        recipients = create_recipients(
          research,
          users,
          role,
          index
        )
      end

      # 回答の登録
      unless research.draft?
        create_answers(recipients, sent_index, created_at)
      end

      # 回答登録後のステータス変更
      if state == :completed
        research.update!(r_status: :completed)
      elsif state == :overdue && index.even?
        research.update!(r_status: :closed)
      end

      research
    end

    # リサーチタイトルの生成
    def research_title(index, topic)
      title = format("%03d｜%sに関する調査", index + 1, topic)

      if index == 5
        title.ljust(50, "あ")
      else
        title
      end
    end

    # リサーチ本文の生成
    def research_body(index, topic)
      if index.zero?
        nil
      elsif index == 5
        "検証用の長文です。".ljust(500, "あ")
      else
        "#{topic}について、ご意見をお聞かせください。"
      end
    end

    # 回答者の生成
    def create_recipients(research, users, role, index)
      # 回答者が存在しない下書き
      return [] if index.zero?

      candidates = users[1...19].reject do |user|
        user.id == research.user_id
      end

      candidates = candidates.rotate(index)

      recipient_count = index.between?(1, 4) ? 5 : 4

      selected_users = if role == :respondent
        [users.first] + candidates.first(recipient_count - 1)
      else
        candidates.first(recipient_count)
      end

      selected_users.map do |user|
        research.research_recipients.create!(user: user)
      end
    end

    # 回答の生成
    def create_answers(recipients, sent_index, sent_at)
      pattern = (sent_index * 13) % 85

      answer_count = case pattern
      when 0...20
        0
      when 20...50
        2
      else
        4
      end

      recipients.each_with_index do |recipient, index|
        answered = index < answer_count

        # 回答者による依頼内容の確認
        if answered || (sent_index + index).even?
          travel_to(sent_at + 30.minutes) do
            recipient.update!(confirmed_at: Time.current)
          end
        end

        next unless answered

        answer = nil

        # 回答の登録
        travel_to(sent_at + 1.hour) do
          answer = Answer.create!(
            research_recipient: recipient,
            content: answer_content(sent_index, index)
          )
        end

        # 依頼者による回答内容の確認
        if (sent_index + index).even?
          travel_to(sent_at + 2.hours) do
            answer.update!(confirmed_at: Time.current)
          end
        end
      end
    end

    # 回答内容の生成
    def answer_content(sent_index, index)
      if sent_index == 2 && index.zero?
        "検証用回答。".ljust(100, "あ")
      else
        ANSWER_CONTENTS[
          (sent_index + index) % ANSWER_CONTENTS.size
        ]
      end
    end

    # 登録ユーザーの生成
    def create_user_contacts(users)
      active_users = users.first(19)

      active_users.each_with_index do |user, index|
        candidates = active_users.reject do |candidate|
          candidate == user
        end

        contact_count = index < 5 ? 6 : 5

        candidates.rotate(index).first(contact_count).each do |contact|
          user.user_contacts.create!(contact: contact)
        end
      end
    end

    # グループの生成
    def create_groups(users)
      member_counts = [0, 1, 5, 0] + [4] * 6 + [3] * 10

      member_counts.each_with_index do |member_count, index|
        owner = index < 4 ? users.first : users[index - 3]

        group = owner.groups.create!(
          name: format("検証グループ%02d", index + 1)
        )

        owner.user_contacts.order(:id).limit(member_count).each do |contact|
          group.group_members.create!(user_contact: contact)
        end
      end
    end

    # お気に入りの生成
    def create_favorites(researches, main_user)
      published_researches = researches.reject(&:draft?)

      # 依頼者のお気に入り
      published_researches.each do |research|
        Favorite.create!(
          user: research.user,
          research: research
        )
      end

      # メインユーザーが回答者となっているリサーチ
      received_researches = published_researches.select do |research|
        research.research_recipients.exists?(user_id: main_user.id)
      end

      received_researches.first(10).each do |research|
        Favorite.create!(
          user: main_user,
          research: research
        )
      end

      # その他の回答者のお気に入り
      published_researches.first(5).each do |research|
        Favorite.create!(
          user: research.research_recipients.first.user,
          research: research
        )
      end
    end

    # 添付ファイルの生成
    def create_attachments(researches)
      filenames = SAMPLE_FILES.keys

      # リサーチへの添付ファイル：15件
      researches.first(11).each_with_index do |research, index|
        file_count = index.zero? ? 5 : 1

        selected_files = Array.new(file_count) do |offset|
          filenames[(index + offset) % filenames.size]
        end

        attach_files(research, selected_files)
      end

      # 回答への添付ファイル：15件
      Answer.order(:id).limit(11).each_with_index do |answer, index|
        file_count = index.zero? ? 5 : 1

        selected_files = Array.new(file_count) do |offset|
          filenames[(index + offset) % filenames.size]
        end

        attach_files(answer, selected_files)
      end
    end

    # ファイルの添付
    def attach_files(record, filenames)
      attachments = filenames.map do |filename|
        path = FILE_DIRECTORY.join(filename)

        {
          io: StringIO.new(File.binread(path)),
          filename: filename,
          content_type: SAMPLE_FILES.fetch(filename)
        }
      end

      record.files = attachments
      record.save!
    end

    # 生成件数の検証
    def verify_counts!
      expected_counts = {
        User => USER_COUNT,
        Research => RESEARCH_COUNT,
        ResearchRecipient => RECIPIENT_COUNT,
        Answer => ANSWER_COUNT,
        Favorite => FAVORITE_COUNT,
        UserContact => CONTACT_COUNT,
        Group => GROUP_COUNT,
        GroupMember => GROUP_MEMBER_COUNT,
        ActiveStorage::Attachment => ATTACHMENT_COUNT,
        ActiveStorage::Blob => ATTACHMENT_COUNT,
        ActiveStorage::VariantRecord => 0
      }

      puts
      puts "===== 生成件数 ====="

      expected_counts.each do |model, expected|
        actual = model.count

        unless actual == expected
          raise "#{model.name}: 予定#{expected}件、実際#{actual}件"
        end

        puts "#{model.name}: #{actual}件"
      end
    end

    # データの整合性確認
    def verify_integrity!
      # 依頼者自身の回答者登録
      if ResearchRecipient.joins(:research)
                          .where("research_recipients.user_id = researches.user_id")
                          .exists?
        raise "依頼者自身が回答者に含まれています。"
      end

      # 自分自身の登録ユーザーへの追加
      if UserContact.where("user_id = contact_id").exists?
        raise "自分自身が登録ユーザーに含まれています。"
      end

      # 回答済みステータスと回答データの整合性
      ResearchRecipient.includes(:answer).find_each do |recipient|
        unless recipient.answered? == recipient.answer.present?
          raise "回答ステータスと回答データが一致していません。"
        end
      end

      # 下書きへの回答登録
      if Answer.joins(research_recipient: :research)
               .where(researches: { r_status: :draft })
               .exists?
        raise "下書きに回答が登録されています。"
      end

      # グループメンバーの所有者確認
      GroupMember.includes(:group, :user_contact).find_each do |member|
        unless member.group.user_id == member.user_contact.user_id
          raise "グループと登録ユーザーの所有者が一致していません。"
        end
      end

      # 第三者検証用ユーザー
      isolated_user = User.find_by!(user_code: "TEST0020")

      if isolated_user.researches.exists? ||
         isolated_user.research_recipients.exists? ||
         isolated_user.user_contacts.exists? ||
         isolated_user.received_user_contacts.exists? ||
         isolated_user.groups.exists? ||
         isolated_user.favorites.exists?
        raise "第三者検証用ユーザーに関連データが存在します。"
      end

      # 外部キーの整合性
      foreign_keys = ActiveRecord::Base.connection
                                    .select_all("PRAGMA foreign_key_check")

      unless foreign_keys.empty?
        raise "外部キー制約に不整合があります。"
      end

      puts
      puts "データ整合性: 正常"
    end

    # 添付ファイルの実体確認
    def verify_attachment_files!
      ActiveStorage::Blob.find_each do |blob|
        unless blob.service.exist?(blob.key)
          raise "添付ファイルの実体が存在しません: #{blob.filename}"
        end
      end

      puts "添付ファイルの実体: 正常"
    end
  end
end

DevelopmentSeeds.run
