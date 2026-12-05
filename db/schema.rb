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

ActiveRecord::Schema[8.1].define(version: 2026_12_05_220000) do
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

  create_table "cost_allocations", force: :cascade do |t|
    t.bigint "order_item_id", null: false
    t.bigint "stock_batch_id", null: false
    t.integer "quantity", null: false
    t.integer "cost_cents", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["order_item_id", "stock_batch_id"], name: "index_cost_allocations_on_order_item_id_and_stock_batch_id", unique: true
    t.index ["order_item_id"], name: "index_cost_allocations_on_order_item_id"
    t.index ["stock_batch_id"], name: "index_cost_allocations_on_stock_batch_id"
    t.check_constraint "cost_cents >= 0", name: "cost_allocations_cost_nonnegative"
    t.check_constraint "quantity > 0", name: "cost_allocations_quantity_positive"
  end

  create_table "event_settings", force: :cascade do |t|
    t.integer "mercado_pago_fee_basis_points", default: 100, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "debit_card_fee_basis_points", default: 89, null: false
    t.integer "credit_card_fee_basis_points", default: 309, null: false
    t.string "brownie_lead_name"
    t.string "hot_chocolate_lead_name"
    t.string "fishing_lead_name"
    t.string "member_four_name"
    t.string "member_five_name"
    t.string "member_six_name"
    t.string "member_seven_name"
    t.boolean "brownie_promo_enabled", default: false, null: false
    t.integer "brownie_promo_quantity", default: 3, null: false
    t.integer "brownie_promo_price_cents", default: 1200, null: false
    t.boolean "brownie_promo_2_enabled", default: false, null: false
    t.integer "brownie_promo_2_quantity", default: 3, null: false
    t.integer "brownie_promo_2_price_cents", default: 1200, null: false
    t.boolean "brownie_chocolate_combo_enabled", default: true, null: false
    t.integer "brownie_chocolate_combo_price_cents", default: 1200, null: false
    t.boolean "target_closing_promo_enabled", default: false, null: false
    t.integer "target_closing_promo_quantity", default: 2, null: false
    t.integer "target_closing_promo_price_cents", default: 2000, null: false
    t.check_constraint "brownie_chocolate_combo_price_cents >= 0", name: "event_settings_combo_price_nonnegative"
    t.check_constraint "brownie_promo_2_price_cents >= 0", name: "event_settings_brownie_promo_2_price_nonnegative"
    t.check_constraint "brownie_promo_2_quantity > 1", name: "event_settings_brownie_promo_2_quantity_positive"
    t.check_constraint "brownie_promo_price_cents >= 0", name: "event_settings_brownie_promo_price_nonnegative"
    t.check_constraint "brownie_promo_quantity > 1", name: "event_settings_brownie_promo_quantity_positive"
    t.check_constraint "credit_card_fee_basis_points >= 0 AND credit_card_fee_basis_points <= 10000", name: "event_settings_credit_card_fee_valid"
    t.check_constraint "debit_card_fee_basis_points >= 0 AND debit_card_fee_basis_points <= 10000", name: "event_settings_debit_card_fee_valid"
    t.check_constraint "mercado_pago_fee_basis_points >= 0 AND mercado_pago_fee_basis_points <= 10000", name: "event_settings_mercado_pago_fee_valid"
    t.check_constraint "target_closing_promo_price_cents >= 0", name: "event_settings_target_promo_price_nonnegative"
    t.check_constraint "target_closing_promo_quantity > 1", name: "event_settings_target_promo_quantity_positive"
  end

  create_table "expenses", force: :cascade do |t|
    t.string "description", null: false
    t.string "category", null: false
    t.integer "amount_cents", null: false
    t.date "incurred_on", null: false
    t.string "status", default: "pending", null: false
    t.date "paid_on"
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "quantity", default: 1, null: false
    t.integer "unit_amount_cents", null: false
    t.integer "discount_cents", default: 0, null: false
    t.string "purchaser_key"
    t.bigint "receipt_id"
    t.index ["category"], name: "index_expenses_on_category"
    t.index ["incurred_on"], name: "index_expenses_on_incurred_on"
    t.index ["purchaser_key"], name: "index_expenses_on_purchaser_key"
    t.index ["receipt_id"], name: "index_expenses_on_receipt_id"
    t.index ["status"], name: "index_expenses_on_status"
    t.check_constraint "amount_cents > 0", name: "expenses_amount_positive"
    t.check_constraint "discount_cents >= 0", name: "expenses_discount_nonnegative"
    t.check_constraint "quantity > 0", name: "expenses_quantity_positive"
    t.check_constraint "unit_amount_cents > 0", name: "expenses_unit_amount_positive"
  end

  create_table "fishing_tickets", force: :cascade do |t|
    t.bigint "order_item_id", null: false
    t.string "code", null: false
    t.string "status", default: "pending", null: false
    t.datetime "redeemed_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["code"], name: "index_fishing_tickets_on_code", unique: true
    t.index ["order_item_id"], name: "index_fishing_tickets_on_order_item_id"
    t.index ["status"], name: "index_fishing_tickets_on_status"
  end

  create_table "order_items", force: :cascade do |t|
    t.bigint "order_id", null: false
    t.bigint "product_id", null: false
    t.string "product_code", null: false
    t.string "product_name_pt", null: false
    t.string "product_name_en", null: false
    t.string "stock_unit", null: false
    t.integer "unit_price_cents", null: false
    t.integer "quantity", null: false
    t.integer "stock_quantity_per_item", null: false
    t.integer "line_total_cents", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "cost_cents", default: 0, null: false
    t.boolean "cost_complete", default: false, null: false
    t.index ["order_id", "product_id"], name: "index_order_items_on_order_id_and_product_id", unique: true
    t.index ["order_id"], name: "index_order_items_on_order_id"
    t.index ["product_id"], name: "index_order_items_on_product_id"
    t.check_constraint "cost_cents >= 0", name: "order_items_cost_nonnegative"
    t.check_constraint "line_total_cents >= 0", name: "order_items_total_nonnegative"
    t.check_constraint "quantity > 0", name: "order_items_quantity_positive"
    t.check_constraint "stock_quantity_per_item > 0", name: "order_items_stock_usage_positive"
    t.check_constraint "unit_price_cents >= 0", name: "order_items_price_nonnegative"
  end

  create_table "orders", force: :cascade do |t|
    t.string "number", null: false
    t.string "checkout_token", null: false
    t.string "status", null: false
    t.string "payment_method", null: false
    t.integer "total_cents", null: false
    t.integer "amount_received_cents", default: 0, null: false
    t.integer "change_cents", default: 0, null: false
    t.datetime "paid_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "provider_fee_cents", default: 0, null: false
    t.integer "provider_fee_basis_points", default: 0, null: false
    t.integer "subtotal_cents", default: 0, null: false
    t.integer "promotion_discount_cents", default: 0, null: false
    t.integer "manual_discount_cents", default: 0, null: false
    t.string "discount_reason"
    t.jsonb "applied_promotions", default: [], null: false
    t.index ["checkout_token"], name: "index_orders_on_checkout_token", unique: true
    t.index ["number"], name: "index_orders_on_number", unique: true
    t.check_constraint "change_cents >= 0", name: "orders_change_nonnegative"
    t.check_constraint "manual_discount_cents >= 0", name: "orders_manual_discount_nonnegative"
    t.check_constraint "promotion_discount_cents >= 0", name: "orders_promotion_discount_nonnegative"
    t.check_constraint "provider_fee_basis_points >= 0", name: "orders_provider_fee_rate_nonnegative"
    t.check_constraint "provider_fee_cents >= 0", name: "orders_provider_fee_nonnegative"
    t.check_constraint "status::text <> 'paid'::text OR amount_received_cents >= total_cents", name: "orders_paid_amount_covers_total"
    t.check_constraint "subtotal_cents >= 0", name: "orders_subtotal_nonnegative"
    t.check_constraint "total_cents > 0", name: "orders_total_positive"
  end

  create_table "payment_attempts", force: :cascade do |t|
    t.bigint "order_id", null: false
    t.string "public_token", null: false
    t.string "provider", default: "mercado_pago", null: false
    t.string "status", default: "creating", null: false
    t.string "idempotency_key", null: false
    t.string "external_order_id"
    t.string "external_payment_id"
    t.text "qr_data"
    t.datetime "expires_at"
    t.jsonb "raw_response", default: {}, null: false
    t.text "error_message"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "cancel_idempotency_key"
    t.index ["cancel_idempotency_key"], name: "index_payment_attempts_on_cancel_idempotency_key", unique: true
    t.index ["external_order_id"], name: "index_payment_attempts_on_external_order_id", unique: true
    t.index ["idempotency_key"], name: "index_payment_attempts_on_idempotency_key", unique: true
    t.index ["order_id"], name: "index_payment_attempts_on_order_id"
    t.index ["public_token"], name: "index_payment_attempts_on_public_token", unique: true
    t.index ["status"], name: "index_payment_attempts_on_status"
  end

  create_table "payment_events", force: :cascade do |t|
    t.string "event_key", null: false
    t.string "resource_id", null: false
    t.jsonb "payload", default: {}, null: false
    t.datetime "processed_at"
    t.text "error_message"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["event_key"], name: "index_payment_events_on_event_key", unique: true
    t.index ["resource_id"], name: "index_payment_events_on_resource_id"
  end

  create_table "products", force: :cascade do |t|
    t.string "code", null: false
    t.string "name_pt", null: false
    t.string "name_en", null: false
    t.integer "price_cents", default: 0, null: false
    t.string "stock_unit", null: false
    t.integer "stock_quantity", default: 0, null: false
    t.integer "capacity_quantity", default: 0, null: false
    t.integer "serving_size", default: 1, null: false
    t.boolean "active", default: true, null: false
    t.integer "lock_version", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["code"], name: "index_products_on_code", unique: true
    t.check_constraint "capacity_quantity >= 0", name: "products_capacity_nonnegative"
    t.check_constraint "price_cents >= 0", name: "products_price_nonnegative"
    t.check_constraint "serving_size > 0", name: "products_serving_positive"
    t.check_constraint "stock_quantity >= 0", name: "products_stock_nonnegative"
  end

  create_table "receipts", force: :cascade do |t|
    t.string "merchant_name"
    t.date "issued_on", null: false
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "stock_batches", force: :cascade do |t|
    t.bigint "product_id", null: false
    t.bigint "expense_id"
    t.string "description", null: false
    t.integer "initial_quantity", null: false
    t.integer "remaining_quantity", null: false
    t.integer "total_cost_cents", null: false
    t.integer "allocated_cost_cents", default: 0, null: false
    t.date "received_on", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["expense_id"], name: "index_stock_batches_on_expense_id"
    t.index ["product_id", "received_on"], name: "index_stock_batches_on_product_id_and_received_on"
    t.index ["product_id"], name: "index_stock_batches_on_product_id"
    t.check_constraint "allocated_cost_cents >= 0 AND allocated_cost_cents <= total_cost_cents", name: "stock_batches_allocated_cost_valid"
    t.check_constraint "initial_quantity > 0", name: "stock_batches_initial_positive"
    t.check_constraint "remaining_quantity >= 0 AND remaining_quantity <= initial_quantity", name: "stock_batches_remaining_valid"
    t.check_constraint "total_cost_cents > 0", name: "stock_batches_cost_positive"
  end

  create_table "stock_movements", force: :cascade do |t|
    t.bigint "product_id", null: false
    t.string "movement_type", null: false
    t.integer "quantity_delta", null: false
    t.integer "stock_after", null: false
    t.string "note"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["product_id"], name: "index_stock_movements_on_product_id"
    t.check_constraint "quantity_delta <> 0", name: "stock_movements_delta_nonzero"
    t.check_constraint "stock_after >= 0", name: "stock_movements_result_nonnegative"
  end

  create_table "stock_reservations", force: :cascade do |t|
    t.bigint "order_item_id", null: false
    t.bigint "product_id", null: false
    t.integer "quantity", null: false
    t.string "status", default: "reserved", null: false
    t.datetime "expires_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["order_item_id"], name: "index_stock_reservations_on_order_item_id", unique: true
    t.index ["product_id", "status"], name: "index_stock_reservations_on_product_id_and_status"
    t.index ["product_id"], name: "index_stock_reservations_on_product_id"
    t.check_constraint "quantity > 0", name: "stock_reservations_quantity_positive"
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "cost_allocations", "order_items"
  add_foreign_key "cost_allocations", "stock_batches"
  add_foreign_key "expenses", "receipts", on_delete: :nullify
  add_foreign_key "fishing_tickets", "order_items"
  add_foreign_key "order_items", "orders"
  add_foreign_key "order_items", "products", on_delete: :restrict
  add_foreign_key "payment_attempts", "orders"
  add_foreign_key "stock_batches", "expenses", on_delete: :nullify
  add_foreign_key "stock_batches", "products"
  add_foreign_key "stock_movements", "products"
  add_foreign_key "stock_reservations", "order_items"
  add_foreign_key "stock_reservations", "products"
end
