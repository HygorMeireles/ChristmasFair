class AddPromotionsAndOrderPricing < ActiveRecord::Migration[8.1]
  def change
    change_table :event_settings, bulk: true do |t|
      t.boolean :brownie_promo_enabled, null: false, default: false
      t.integer :brownie_promo_quantity, null: false, default: 3
      t.integer :brownie_promo_price_cents, null: false, default: 1_200
      t.boolean :brownie_chocolate_combo_enabled, null: false, default: false
      t.integer :brownie_chocolate_combo_price_cents, null: false, default: 1_200
      t.boolean :target_closing_promo_enabled, null: false, default: false
      t.integer :target_closing_promo_quantity, null: false, default: 2
      t.integer :target_closing_promo_price_cents, null: false, default: 2_000
    end

    change_table :orders, bulk: true do |t|
      t.integer :subtotal_cents, null: false, default: 0
      t.integer :promotion_discount_cents, null: false, default: 0
      t.integer :manual_discount_cents, null: false, default: 0
      t.string :discount_reason
      t.jsonb :applied_promotions, null: false, default: []
    end

    reversible do |direction|
      direction.up { execute "UPDATE orders SET subtotal_cents = total_cents" }
    end

    add_check_constraint :event_settings, "brownie_promo_quantity > 1", name: "event_settings_brownie_promo_quantity_positive"
    add_check_constraint :event_settings, "brownie_promo_price_cents >= 0", name: "event_settings_brownie_promo_price_nonnegative"
    add_check_constraint :event_settings, "brownie_chocolate_combo_price_cents >= 0", name: "event_settings_combo_price_nonnegative"
    add_check_constraint :event_settings, "target_closing_promo_quantity > 1", name: "event_settings_target_promo_quantity_positive"
    add_check_constraint :event_settings, "target_closing_promo_price_cents >= 0", name: "event_settings_target_promo_price_nonnegative"
    add_check_constraint :orders, "subtotal_cents >= 0", name: "orders_subtotal_nonnegative"
    add_check_constraint :orders, "promotion_discount_cents >= 0", name: "orders_promotion_discount_nonnegative"
    add_check_constraint :orders, "manual_discount_cents >= 0", name: "orders_manual_discount_nonnegative"
  end
end
