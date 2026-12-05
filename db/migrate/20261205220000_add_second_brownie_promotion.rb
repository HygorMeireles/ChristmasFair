class AddSecondBrowniePromotion < ActiveRecord::Migration[8.1]
  def change
    change_table :event_settings, bulk: true do |t|
      t.boolean :brownie_promo_2_enabled, null: false, default: false
      t.integer :brownie_promo_2_quantity, null: false, default: 3
      t.integer :brownie_promo_2_price_cents, null: false, default: 1_200
    end

    add_check_constraint :event_settings, "brownie_promo_2_quantity > 1", name: "event_settings_brownie_promo_2_quantity_positive"
    add_check_constraint :event_settings, "brownie_promo_2_price_cents >= 0", name: "event_settings_brownie_promo_2_price_nonnegative"
  end
end
