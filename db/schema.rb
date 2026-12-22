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

ActiveRecord::Schema[8.1].define(version: 2026_12_16_010001) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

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

  create_table "record_books", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "name", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id", "name"], name: "index_record_books_on_user_id_and_name", unique: true
    t.index ["user_id"], name: "index_record_books_on_user_id"
  end

  create_table "record_pages", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.date "record_date", null: false
    t.text "body", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "record_book_id", null: false
    t.jsonb "editor_data", default: {"elements"=>[]}, null: false
    t.string "paper_style", default: "grid", null: false
    t.string "visibility", default: "private", null: false
    t.string "tags", default: [], null: false, array: true
    t.index ["record_book_id"], name: "index_record_pages_on_record_book_id"
    t.index ["user_id", "record_date"], name: "index_record_pages_on_user_id_and_record_date"
    t.check_constraint "char_length(body) <= 1000", name: "record_pages_body_length_limit"
    t.check_constraint "paper_style::text = ANY (ARRAY['blank'::character varying, 'grid'::character varying, 'dot'::character varying, 'line'::character varying]::text[])", name: "record_pages_paper_style_valid"
    t.check_constraint "visibility::text = ANY (ARRAY['private'::character varying, 'link'::character varying, 'public'::character varying]::text[])", name: "record_pages_visibility_valid"
  end

  create_table "sessions", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_sessions_on_user_id"
  end

  create_table "users", force: :cascade do |t|
    t.string "email_address", null: false
    t.string "display_name", null: false
    t.string "password_digest", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["email_address"], name: "index_users_on_email_address", unique: true
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "record_books", "users"
  add_foreign_key "record_pages", "record_books"
  add_foreign_key "record_pages", "users"
  add_foreign_key "sessions", "users"
end
