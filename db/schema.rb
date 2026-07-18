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

ActiveRecord::Schema[8.1].define(version: 2026_07_18_234040) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "appointments", force: :cascade do |t|
    t.datetime "cancelled_at"
    t.datetime "created_at", null: false
    t.datetime "ends_at", null: false
    t.bigint "patient_id", null: false
    t.bigint "professional_id", null: false
    t.datetime "scheduled_at", null: false
    t.integer "session_mode", default: 0, null: false
    t.integer "status", default: 2, null: false
    t.datetime "updated_at", null: false
    t.index ["patient_id", "scheduled_at"], name: "index_appointments_on_patient_id_and_scheduled_at"
    t.index ["patient_id"], name: "index_appointments_on_patient_id"
    t.index ["professional_id", "scheduled_at"], name: "index_appointments_on_professional_id_and_scheduled_at", unique: true
    t.index ["professional_id"], name: "index_appointments_on_professional_id"
  end

  create_table "conversations", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "patient_id", null: false
    t.datetime "patient_last_read_at"
    t.bigint "professional_id", null: false
    t.datetime "professional_last_read_at"
    t.datetime "updated_at", null: false
    t.index ["patient_id", "professional_id"], name: "index_conversations_on_patient_id_and_professional_id", unique: true
    t.index ["patient_id"], name: "index_conversations_on_patient_id"
    t.index ["professional_id"], name: "index_conversations_on_professional_id"
  end

  create_table "messages", force: :cascade do |t|
    t.text "body", null: false
    t.bigint "conversation_id", null: false
    t.datetime "created_at", null: false
    t.bigint "sender_id", null: false
    t.datetime "updated_at", null: false
    t.index ["conversation_id"], name: "index_messages_on_conversation_id"
    t.index ["sender_id"], name: "index_messages_on_sender_id"
  end

  create_table "patients", force: :cascade do |t|
    t.string "associated_conditions", default: "", null: false
    t.text "bio"
    t.date "birth_date"
    t.datetime "created_at", null: false
    t.string "full_name", null: false
    t.string "location"
    t.boolean "needs_specialized_care", default: false, null: false
    t.string "phone"
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["user_id"], name: "index_patients_on_user_id", unique: true
  end

  create_table "professional_schedules", force: :cascade do |t|
    t.boolean "active", default: true, null: false
    t.integer "break_duration_minutes", default: 15, null: false
    t.datetime "created_at", null: false
    t.time "ends_at", null: false
    t.time "lunch_ends_at"
    t.time "lunch_starts_at"
    t.bigint "professional_id", null: false
    t.integer "slot_duration_minutes", default: 60, null: false
    t.time "starts_at", null: false
    t.datetime "updated_at", null: false
    t.integer "weekday", null: false
    t.index ["professional_id", "weekday"], name: "index_professional_schedules_on_professional_id_and_weekday", unique: true
    t.index ["professional_id"], name: "index_professional_schedules_on_professional_id"
  end

  create_table "professional_time_offs", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "ends_at", null: false
    t.integer "kind", default: 0, null: false
    t.string "notes"
    t.bigint "professional_id", null: false
    t.datetime "starts_at", null: false
    t.datetime "updated_at", null: false
    t.index ["professional_id", "starts_at", "ends_at"], name: "index_professional_time_offs_on_professional_and_range"
    t.index ["professional_id"], name: "index_professional_time_offs_on_professional_id"
  end

  create_table "professionals", force: :cascade do |t|
    t.string "audiences", default: "", null: false
    t.text "bio"
    t.datetime "created_at", null: false
    t.string "crp", null: false
    t.string "full_name", null: false
    t.string "gender", default: "", null: false
    t.string "location"
    t.string "phone"
    t.boolean "published", default: false, null: false
    t.integer "session_price_cents", default: 0, null: false
    t.string "specialties", default: "", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["crp"], name: "index_professionals_on_crp", unique: true
    t.index ["gender"], name: "index_professionals_on_gender"
    t.index ["published"], name: "index_professionals_on_published"
    t.index ["user_id"], name: "index_professionals_on_user_id", unique: true
  end

  create_table "task_records", id: false, force: :cascade do |t|
    t.string "version", null: false
  end

  create_table "users", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "full_name"
    t.datetime "remember_created_at"
    t.datetime "reset_password_sent_at"
    t.string "reset_password_token"
    t.integer "role"
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
  end

  add_foreign_key "appointments", "patients"
  add_foreign_key "appointments", "professionals"
  add_foreign_key "conversations", "patients"
  add_foreign_key "conversations", "professionals"
  add_foreign_key "messages", "conversations"
  add_foreign_key "messages", "users", column: "sender_id"
  add_foreign_key "patients", "users"
  add_foreign_key "professional_schedules", "professionals"
  add_foreign_key "professional_time_offs", "professionals"
  add_foreign_key "professionals", "users"
end
