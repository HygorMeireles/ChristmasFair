require "test_helper"

module Financial
  class ItemRevenueTest < ActiveSupport::TestCase
    test "takes each promotion only from the products it covers" do
      order = sale({ "brownie" => [ 1, 500 ], "hot_chocolate" => [ 1, 700 ], "fishing" => [ 1, 1_000 ] },
        total: 2_080, promotions: [ { "code" => "brownie_chocolate_combo", "count" => 1, "discount_cents" => 120 } ])

      assert_equal({ "brownie" => 450, "hot_chocolate" => 630, "fishing" => 1_000 }, revenue(order))
    end

    test "spreads a manual discount over every item without losing cents" do
      order = sale({ "brownie" => [ 1, 500 ], "hot_chocolate" => [ 1, 700 ] }, total: 1_000, manual: 200)

      assert_equal({ "brownie" => 417, "hot_chocolate" => 583 }, revenue(order))
    end

    test "keeps full prices when there is no discount" do
      order = sale({ "brownie" => [ 2, 500 ], "fishing" => [ 1, 1_000 ] }, total: 2_000)

      assert_equal({ "brownie" => 1_000, "fishing" => 1_000 }, revenue(order))
    end

    private

    def sale(lines, total:, manual: 0, promotions: [])
      subtotal = lines.values.sum { |quantity, price| quantity * price }
      order = Order.create!(
        checkout_token: SecureRandom.uuid, status: "pending", payment_method: "pix",
        total_cents: total, subtotal_cents: subtotal, manual_discount_cents: manual,
        promotion_discount_cents: subtotal - manual - total, applied_promotions: promotions,
        discount_reason: (manual.positive? ? "Cortesia" : nil), amount_received_cents: 0, change_cents: 0
      )
      lines.each do |code, (quantity, price)|
        product = products(code)
        order.order_items.create!(
          product:, product_code: code, product_name_pt: code, product_name_en: code, stock_unit: product.stock_unit,
          unit_price_cents: price, quantity:, stock_quantity_per_item: 1, line_total_cents: quantity * price
        )
      end
      order.reload
    end

    def revenue(order)
      cents = ItemRevenue.call(order)
      order.order_items.to_h { |item| [ item.product_code, cents.fetch(item.id) ] }
    end
  end
end
