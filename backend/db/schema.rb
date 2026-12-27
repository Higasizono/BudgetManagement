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

ActiveRecord::Schema[8.1].define(version: 2026_12_27_231500) do
  create_table "budgets", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", force: :cascade do |t|
    t.date "target_month", null: false
    t.integer "amount", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["target_month"], name: "index_budgets_on_target_month", unique: true
    t.check_constraint "`amount` between 1 and 9999999", name: "chk_budgets_amount"
    t.check_constraint "`target_month` between _utf8mb4'2000-01-01' and _utf8mb4'2099-12-01'", name: "chk_budgets_target_month_range"
    t.check_constraint "dayofmonth(`target_month`) = 1", name: "chk_budgets_target_month_first_day"
  end

  create_table "categories", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", force: :cascade do |t|
    t.string "kind", limit: 10, null: false
    t.string "name", limit: 20, null: false
    t.integer "position", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["kind", "name"], name: "index_categories_on_kind_and_name", unique: true
    t.index ["kind", "position"], name: "index_categories_on_kind_and_position", unique: true
    t.check_constraint "`kind` in (_utf8mb4'income',_utf8mb4'expense')", name: "chk_categories_kind"
    t.check_constraint "`position` >= 1", name: "chk_categories_position"
  end

  create_table "entries", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", force: :cascade do |t|
    t.date "occurred_on", null: false
    t.string "kind", limit: 10, null: false
    t.bigint "category_id", null: false
    t.integer "amount", null: false
    t.string "memo", limit: 100
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["category_id"], name: "index_entries_on_category_id"
    t.index ["occurred_on", "created_at"], name: "index_entries_on_occurred_on_and_created_at"
    t.check_constraint "`amount` between 1 and 9999999", name: "chk_entries_amount"
    t.check_constraint "`kind` in (_utf8mb4'income',_utf8mb4'expense')", name: "chk_entries_kind"
    t.check_constraint "`occurred_on` between _utf8mb4'2000-01-01' and _utf8mb4'2099-12-31'", name: "chk_entries_occurred_on"
  end

  add_foreign_key "entries", "categories", name: "fk_entries_category_id"
end
