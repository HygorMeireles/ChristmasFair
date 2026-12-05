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

  test "combines two brownie tiers into the cheapest mix" do
    @setting.update!(
      brownie_promo_quantity: 2, brownie_promo_price_cents: 1_000,
      brownie_promo_2_enabled: true, brownie_promo_2_quantity: 3, brownie_promo_2_price_cents: 1_200,
      brownie_chocolate_combo_enabled: false
    )
    totals = (1..7).to_h do |count|
      [ count, Pricing::CalculateOrder.call(products: Product.where(code: "brownie"), quantities: { brownie: count }, setting: @setting).total_cents ]
    end

    assert_equal({ 1 => 600, 2 => 1_000, 3 => 1_200, 4 => 1_800, 5 => 2_200, 6 => 2_400, 7 => 3_000 }, totals)

    five = Pricing::CalculateOrder.call(products: Product.where(code: "brownie"), quantities: { brownie: 5 }, setting: @setting)
    assert_equal [ [ "brownie_quantity", 1, 200 ], [ "brownie_quantity_2", 1, 600 ] ],
      five.applied_promotions.map { |promotion| promotion.values_at("code", "count", "discount_cents") }
  end

  test "the second brownie tier works on its own" do
    @setting.update!(brownie_promo_enabled: false, brownie_promo_2_enabled: true, brownie_promo_2_quantity: 3, brownie_promo_2_price_cents: 1_200)

    result = Pricing::CalculateOrder.call(products: Product.where(code: "brownie"), quantities: { brownie: 3 }, setting: @setting)

    assert_equal 1_200, result.total_cents
    assert_equal %w[brownie_quantity_2], result.applied_promotions.pluck("code")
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
