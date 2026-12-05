require "test_helper"

class Pricing::CalculateOrderTest < ActiveSupport::TestCase
  setup do
    products(:brownie).update!(price_cents: 600)
    products(:hot_chocolate).update!(price_cents: 800)
    products(:fishing).update!(price_cents: 1_400)
    @setting = EventSetting.current
    @setting.update!(
      brownie_promo_enabled: true,
      brownie_promo_quantity: 3,
      brownie_promo_price_cents: 1_200,
      brownie_chocolate_combo_enabled: true,
      brownie_chocolate_combo_price_cents: 1_200,
      target_closing_promo_enabled: false
    )
  end

  test "chooses the cheapest combination without reusing a brownie" do
    result = Pricing::CalculateOrder.call(
      products: Product.where(code: %w[brownie hot_chocolate]),
      quantities: { brownie: 3, hot_chocolate: 1 },
      setting: @setting
    )

    assert_equal 2_600, result.subtotal_cents
    assert_equal 600, result.promotion_discount_cents
    assert_equal 2_000, result.total_cents
    assert_equal %w[brownie_quantity], result.applied_promotions.pluck("code")
  end

  test "records a manual discount and requires its reason" do
    result = Pricing::CalculateOrder.call(
      products: Product.where(code: "brownie"),
      quantities: { brownie: 1 },
      setting: @setting,
      final_total_brl: "5,00",
      discount_reason: "Cortesia"
    )

    assert_equal 600, result.subtotal_cents
    assert_equal 100, result.manual_discount_cents
    assert_equal 500, result.total_cents
    assert_equal "Cortesia", result.discount_reason

    assert_raises(Pricing::CalculateOrder::InvalidPricing) do
      Pricing::CalculateOrder.call(
        products: Product.where(code: "brownie"),
        quantities: { brownie: 1 },
        setting: @setting,
        final_total_brl: "5,00"
      )
    end
  end

  test "applies target closing promotion only when enabled" do
    @setting.update!(target_closing_promo_enabled: true, target_closing_promo_quantity: 2, target_closing_promo_price_cents: 2_000)

    result = Pricing::CalculateOrder.call(
      products: Product.where(code: "fishing"),
      quantities: { fishing: 2 },
      setting: @setting
    )

    assert_equal 2_800, result.subtotal_cents
    assert_equal 800, result.promotion_discount_cents
    assert_equal 2_000, result.total_cents
  end
end
