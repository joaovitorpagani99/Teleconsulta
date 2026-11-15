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

ActiveRecord::Schema[8.1].define(version: 2026_11_15_210000) do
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

  create_table "appointments", force: :cascade do |t|
    t.bigint "patient_id", null: false
    t.bigint "professional_id", null: false
    t.datetime "scheduled_at", null: false
    t.integer "session_mode", default: 0, null: false
    t.integer "status", default: 2, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "ends_at", null: false
    t.datetime "cancelled_at"
    t.index ["patient_id", "scheduled_at"], name: "index_appointments_on_patient_id_and_scheduled_at"
    t.index ["patient_id"], name: "index_appointments_on_patient_id"
    t.index ["professional_id", "scheduled_at"], name: "index_appointments_on_professional_id_and_scheduled_at", unique: true
    t.index ["professional_id"], name: "index_appointments_on_professional_id"
  end

  create_table "conversations", force: :cascade do |t|
    t.bigint "patient_id", null: false
    t.bigint "professional_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "patient_last_read_at"
    t.datetime "professional_last_read_at"
    t.index ["patient_id", "professional_id"], name: "index_conversations_on_patient_id_and_professional_id", unique: true
    t.index ["patient_id"], name: "index_conversations_on_patient_id"
    t.index ["professional_id"], name: "index_conversations_on_professional_id"
  end

  create_table "favorites", force: :cascade do |t|
    t.bigint "patient_id", null: false
    t.bigint "professional_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["patient_id", "professional_id"], name: "index_favorites_on_patient_id_and_professional_id", unique: true
    t.index ["patient_id"], name: "index_favorites_on_patient_id"
    t.index ["professional_id"], name: "index_favorites_on_professional_id"
  end

  create_table "messages", force: :cascade do |t|
    t.bigint "conversation_id", null: false
    t.bigint "sender_id", null: false
    t.text "body", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["conversation_id"], name: "index_messages_on_conversation_id"
    t.index ["sender_id"], name: "index_messages_on_sender_id"
  end

  create_table "patients", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "full_name", null: false
    t.string "phone"
    t.date "birth_date"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.text "bio"
    t.string "location"
    t.boolean "needs_specialized_care", default: false, null: false
    t.string "associated_conditions", default: "", null: false
    t.string "phone_country_code", default: "+55", null: false
    t.string "country"
    t.index ["user_id"], name: "index_patients_on_user_id", unique: true
  end

  create_table "professional_schedules", force: :cascade do |t|
    t.bigint "professional_id", null: false
    t.integer "weekday", null: false
    t.time "starts_at", null: false
    t.time "ends_at", null: false
    t.integer "slot_duration_minutes", default: 60, null: false
    t.integer "break_duration_minutes", default: 15, null: false
    t.time "lunch_starts_at"
    t.time "lunch_ends_at"
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["professional_id", "weekday"], name: "index_professional_schedules_on_professional_id_and_weekday", unique: true
    t.index ["professional_id"], name: "index_professional_schedules_on_professional_id"
  end

  create_table "professional_time_offs", force: :cascade do |t|
    t.bigint "professional_id", null: false
    t.datetime "starts_at", null: false
    t.datetime "ends_at", null: false
    t.integer "kind", default: 0, null: false
    t.string "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["professional_id", "starts_at", "ends_at"], name: "index_professional_time_offs_on_professional_and_range"
    t.index ["professional_id"], name: "index_professional_time_offs_on_professional_id"
  end

  create_table "professionals", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "full_name", null: false
    t.string "crp", null: false
    t.string "phone"
    t.text "bio"
    t.string "specialties", default: "", null: false
    t.integer "session_price_cents", default: 0, null: false
    t.boolean "published", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "gender", default: "", null: false
    t.string "audiences", default: "", null: false
    t.string "location"
    t.string "phone_country_code", default: "+55", null: false
    t.string "country"
    t.string "instagram_url"
    t.string "linkedin_url"
    t.index ["crp"], name: "index_professionals_on_crp", unique: true
    t.index ["gender"], name: "index_professionals_on_gender"
    t.index ["published"], name: "index_professionals_on_published"
    t.index ["user_id"], name: "index_professionals_on_user_id", unique: true
  end

  create_table "task_records", id: false, force: :cascade do |t|
    t.string "version", null: false
  end

  create_table "users", force: :cascade do |t|
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "reset_password_token"
    t.datetime "reset_password_sent_at"
    t.datetime "remember_created_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "full_name"
    t.integer "role"
    t.string "provider"
    t.string "uid"
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["provider", "uid"], name: "index_users_on_provider_and_uid", unique: true
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "appointments", "patients"
  add_foreign_key "appointments", "professionals"
  add_foreign_key "conversations", "patients"
  add_foreign_key "conversations", "professionals"
  add_foreign_key "favorites", "patients"
  add_foreign_key "favorites", "professionals"
  add_foreign_key "messages", "conversations"
  add_foreign_key "messages", "users", column: "sender_id"
  add_foreign_key "patients", "users"
  add_foreign_key "professional_schedules", "professionals"
  add_foreign_key "professional_time_offs", "professionals"
  add_foreign_key "professionals", "users"
end
