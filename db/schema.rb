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

ActiveRecord::Schema[8.1].define(version: 2026_12_27_210000) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "babies", force: :cascade do |t|
    t.boolean "singleton", default: true, null: false
    t.string "name", default: "", null: false
    t.date "born_on"
    t.integer "bedtime", default: 1140, null: false
    t.integer "usual_naps", default: 3, null: false
    t.integer "short_nap", default: 45, null: false
    t.integer "short_nap_cut", default: 15, null: false
    t.integer "day_sleep_guide", default: 210, null: false
    t.integer "morning_from", default: 360, null: false
    t.integer "night_from", default: 1080, null: false
    t.integer "windows_3", default: [120, 135, 150, 165], null: false, array: true
    t.integer "windows_2", default: [165, 180, 195], null: false, array: true
    t.boolean "follow_patterns", default: true, null: false
    t.integer "chosen_naps"
    t.date "chosen_on"
    t.bigint "alerted_entry_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["singleton"], name: "index_babies_on_singleton", unique: true
    t.check_constraint "singleton", name: "babies_only_one"
  end

  create_table "entries", force: :cascade do |t|
    t.bigint "baby_id", null: false
    t.bigint "user_id"
    t.string "client_id", null: false
    t.string "kind", null: false
    t.datetime "occurred_at", null: false
    t.string "place"
    t.string "sleep_kind"
    t.decimal "ounces", precision: 3, scale: 1
    t.boolean "unsure", default: false, null: false
    t.datetime "deleted_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["baby_id", "occurred_at"], name: "index_entries_on_baby_id_and_occurred_at"
    t.index ["client_id"], name: "index_entries_on_client_id", unique: true
    t.index ["user_id"], name: "index_entries_on_user_id"
  end

  create_table "push_subscriptions", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "endpoint", null: false
    t.string "p256dh_key", null: false
    t.string "auth_key", null: false
    t.string "device_label"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["endpoint"], name: "index_push_subscriptions_on_endpoint", unique: true
    t.index ["user_id"], name: "index_push_subscriptions_on_user_id"
  end

  create_table "sick_spells", force: :cascade do |t|
    t.bigint "baby_id", null: false
    t.datetime "started_at", null: false
    t.datetime "ended_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["baby_id"], name: "index_sick_spells_on_baby_id"
  end

  create_table "users", force: :cascade do |t|
    t.string "google_uid", null: false
    t.string "email", null: false
    t.string "name", null: false
    t.string "avatar_url"
    t.boolean "notify_nap_window", default: true, null: false
    t.boolean "notify_partner_day", default: true, null: false
    t.boolean "notify_partner_night", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["google_uid"], name: "index_users_on_google_uid", unique: true
  end

  add_foreign_key "entries", "babies"
  add_foreign_key "entries", "users"
  add_foreign_key "push_subscriptions", "users"
  add_foreign_key "sick_spells", "babies"
end
