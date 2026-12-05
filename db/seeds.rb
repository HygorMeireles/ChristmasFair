# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The code here should be idempotent so that it can be executed at any point in every environment.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).
#
# Example:
#
#   ["Action", "Comedy", "Drama", "Horror"].each do |genre_name|
#     MovieGenre.find_or_create_by!(name: genre_name)
#   end
products = [
  { code: "brownie", name_pt: "Brownie recheado com leite Ninho", name_en: "Ninho-filled brownie", stock_unit: "unit", serving_size: 1, price_cents: 600 },
  { code: "hot_chocolate", name_pt: "Chocolate quente", name_en: "Hot chocolate", stock_unit: "ml", serving_size: 240, price_cents: 800 },
  { code: "fishing", name_pt: "Arremesso ao alvo", name_en: "Christmas target toss", stock_unit: "unit", serving_size: 1, price_cents: 1_400 }
]

products.each do |attributes|
  product = Product.find_or_initialize_by(code: attributes[:code])
  product.assign_attributes(attributes) if product.new_record?
  product.price_cents ||= attributes[:price_cents] || 0
  product.stock_quantity ||= 0
  product.capacity_quantity ||= 0
  product.active = true if product.active.nil?
  product.lock_version ||= 0
  product.save!
end

setting = EventSetting.current
setting.update!(
  brownie_promo_enabled: false,
  brownie_promo_quantity: 3,
  brownie_promo_price_cents: 1_200,
  brownie_chocolate_combo_enabled: true,
  brownie_chocolate_combo_price_cents: 1_200,
  target_closing_promo_enabled: false,
  target_closing_promo_quantity: 2,
  target_closing_promo_price_cents: 2_000
) if setting.previously_new_record?
