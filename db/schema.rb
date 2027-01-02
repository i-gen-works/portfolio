# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2027_01_01_043951) do
  create_table "active_storage_attachments", force: :cascade do |t|
    t.string "name", null: false
    t.string "record_type", null: false
    t.bigint "record_id", null: false
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.string "key", null: false
    t.string "filename", null: false
    t.string "content_type"
    t.text "metadata"
    t.string "service_name", null: false
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.datetime "created_at", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "answers", force: :cascade do |t|
    t.integer "research_recipient_id", null: false
    t.text "content", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "confirmed_at"
    t.index ["research_recipient_id"], name: "index_answers_on_research_recipient_id", unique: true
    t.check_constraint "length(content) <= 100", name: "answers_content_length"
  end

  create_table "favorites", force: :cascade do |t|
    t.integer "user_id", null: false
    t.integer "research_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["research_id"], name: "index_favorites_on_research_id"
    t.index ["user_id", "research_id"], name: "index_favorites_on_user_id_and_research_id", unique: true
  end

  create_table "group_members", force: :cascade do |t|
    t.integer "group_id", null: false
    t.integer "user_contact_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["group_id", "user_contact_id"], name: "index_group_members_on_group_id_and_user_contact_id", unique: true
    t.index ["user_contact_id"], name: "index_group_members_on_user_contact_id"
  end

  create_table "groups", force: :cascade do |t|
    t.integer "user_id", null: false
    t.string "name", limit: 20, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id", "name"], name: "index_groups_on_user_id_and_name", unique: true
    t.check_constraint "length(name) <= 20", name: "groups_name_length"
  end

  create_table "research_recipients", force: :cascade do |t|
    t.integer "user_id", null: false
    t.integer "research_id", null: false
    t.integer "rr_status", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "confirmed_at"
    t.index ["research_id"], name: "index_research_recipients_on_research_id"
    t.index ["user_id", "research_id"], name: "index_research_recipients_on_user_id_and_research_id", unique: true
    t.check_constraint "rr_status IN (0, 1)", name: "research_recipients_valid_rr_status"
  end

  create_table "researches", force: :cascade do |t|
    t.integer "user_id", null: false
    t.string "title", null: false
    t.text "body"
    t.datetime "deadline"
    t.integer "r_status", default: 3, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "sent_at"
    t.index ["user_id"], name: "index_researches_on_user_id"
    t.check_constraint "length(body) <= 500", name: "researches_body_length"
    t.check_constraint "length(title) <= 50", name: "researches_title_length"
    t.check_constraint "r_status = 3 OR (body IS NOT NULL AND deadline IS NOT NULL AND sent_at IS NOT NULL)", name: "researches_required_fields_when_sent"
    t.check_constraint "r_status IN (0, 2, 3)", name: "researches_valid_r_status"
  end

  create_table "user_contacts", force: :cascade do |t|
    t.integer "user_id", null: false
    t.integer "contact_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["contact_id"], name: "index_user_contacts_on_contact_id"
    t.index ["user_id", "contact_id"], name: "index_user_contacts_on_user_id_and_contact_id", unique: true
    t.check_constraint "user_id <> contact_id", name: "user_contacts_prevent_self_contact"
  end

  create_table "users", force: :cascade do |t|
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "reset_password_token"
    t.datetime "reset_password_sent_at"
    t.datetime "remember_created_at"
    t.string "user_code", null: false
    t.string "name", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
    t.index ["user_code"], name: "index_users_on_user_code", unique: true
    t.check_constraint "length(name) <= 20", name: "users_name_length"
    t.check_constraint "length(user_code) BETWEEN 4 AND 20", name: "users_user_code_length"
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "answers", "research_recipients"
  add_foreign_key "favorites", "researches"
  add_foreign_key "favorites", "users"
  add_foreign_key "group_members", "groups"
  add_foreign_key "group_members", "user_contacts"
  add_foreign_key "groups", "users"
  add_foreign_key "research_recipients", "researches"
  add_foreign_key "research_recipients", "users"
  add_foreign_key "researches", "users"
  add_foreign_key "user_contacts", "users"
  add_foreign_key "user_contacts", "users", column: "contact_id"
end
