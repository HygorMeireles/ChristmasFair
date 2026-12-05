require "test_helper"

class MercadoPago::OrdersClientTest < ActiveSupport::TestCase
  test "items keep their prices when there is no discount" do
    order = build_order(total_cents: 1200, lines: [ [ products(:brownie), 600, 2 ] ])

    items = payload(order)[:items]

    assert_equal "12.00", payload(order)[:total_amount]
    assert_equal [ [ "6.00", 2 ] ], items.map { |item| [ item[:unit_price], item[:quantity] ] }
  end

  test "a quantity promotion lowers the unit price so items match the total" do
    order = build_order(total_cents: 1000, lines: [ [ products(:brownie), 600, 2 ] ])

    assert_items_match_total payload(order)
    assert_equal [ [ "5.00", 2 ] ], payload(order)[:items].map { |item| [ item[:unit_price], item[:quantity] ] }
  end

  test "a discount that does not split evenly sends the line as one item" do
    order = build_order(total_cents: 1000, lines: [ [ products(:brownie), 600, 3 ] ])

    item = payload(order)[:items].sole
    assert_equal [ "3x #{products(:brownie).name_pt}", "10.00", 1 ], [ item[:title], item[:unit_price], item[:quantity] ]
  end

  test "a discount across several products still adds up to the total" do
    hot_chocolate = Product.where.not(id: products(:brownie).id).first!
    order = build_order(total_cents: 1200, lines: [ [ products(:brownie), 600, 1 ], [ hot_chocolate, 800, 1 ] ])

    assert_items_match_total payload(order)
  end

  private

  def payload(order)
    MercadoPago::OrdersClient.new.send(:create_payload, order)
  end

  def assert_items_match_total(payload)
    sum = payload[:items].sum { |item| (BigDecimal(item[:unit_price]) * 100).round * item[:quantity] }
    assert_equal (BigDecimal(payload[:total_amount]) * 100).round, sum
  end

  def build_order(total_cents:, lines:)
    subtotal = lines.sum { |_product, price, quantity| price * quantity }
    order = Order.create!(
      checkout_token: SecureRandom.uuid, status: "pending", payment_method: "pix",
      total_cents:, subtotal_cents: subtotal, promotion_discount_cents: subtotal - total_cents,
      manual_discount_cents: 0, applied_promotions: [], amount_received_cents: 0, change_cents: 0
    )
    lines.each do |product, price, quantity|
      order.order_items.create!(
        product:, product_code: product.code, product_name_pt: product.name_pt, product_name_en: product.name_en,
        stock_unit: product.stock_unit, unit_price_cents: price, quantity:,
        stock_quantity_per_item: product.serving_size, line_total_cents: price * quantity
      )
    end
    order
  end
end
