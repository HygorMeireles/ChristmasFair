module Pricing
  class CalculateOrder
    class InvalidPricing < StandardError; end

    Result = Data.define(
      :subtotal_cents, :promotion_discount_cents, :manual_discount_cents,
      :total_cents, :discount_reason, :applied_promotions
    )

    def self.call(products:, quantities:, setting: EventSetting.current, final_total_brl: nil, discount_reason: nil)
      new(products:, quantities:, setting:, final_total_brl:, discount_reason:).call
    end

    def initialize(products:, quantities:, setting:, final_total_brl:, discount_reason:)
      @products = products.index_by(&:code)
      @quantities = quantities.stringify_keys
      @setting = setting
      @final_total_brl = final_total_brl
      @discount_reason = discount_reason.to_s.strip
    end

    def call
      subtotal = products.sum { |code, product| product.price_cents * quantity_for(code) }
      raise InvalidPricing, I18n.t("checkout.invalid_total") unless subtotal.positive?

      promotional_total, promotions = best_promotional_price(subtotal)
      manual_total = parse_manual_total(promotional_total)
      manual_discount = promotional_total - manual_total
      if manual_discount.positive? && discount_reason.blank?
        raise InvalidPricing, I18n.t("checkout.discount_reason_required")
      end

      Result.new(
        subtotal_cents: subtotal,
        promotion_discount_cents: subtotal - promotional_total,
        manual_discount_cents: manual_discount,
        total_cents: manual_total,
        discount_reason: manual_discount.positive? ? discount_reason : nil,
        applied_promotions: promotions
      )
    end

    private

    attr_reader :products, :quantities, :setting, :final_total_brl, :discount_reason

    def quantity_for(code)
      quantities.fetch(code, 0).to_i
    end

    def best_promotional_price(subtotal)
      brownie_quantity = quantity_for("brownie")
      chocolate_quantity = quantity_for("hot_chocolate")
      target_quantity = quantity_for("fishing")
      max_combos = combo_available? ? [ brownie_quantity, chocolate_quantity ].min : 0
      best = [ subtotal, [] ]

      (0..max_combos).each do |combo_count|
        total = subtotal
        promotions = []

        if combo_count.positive?
          normal = combo_count * (price_for("brownie") + price_for("hot_chocolate"))
          promotional = combo_count * setting.brownie_chocolate_combo_price_cents
          if promotional < normal
            total -= normal - promotional
            promotions << promotion("brownie_chocolate_combo", combo_count, normal - promotional)
          end
        end

        brownie_quantity_packs(brownie_quantity - combo_count).each do |code, quantity, price, packs|
          discount = packs * ((price_for("brownie") * quantity) - price)
          total -= discount
          promotions << promotion(code, packs, discount)
        end

        target_packs = promotion_pack_count(
          enabled: setting.target_closing_promo_enabled?,
          quantity: setting.target_closing_promo_quantity,
          price: setting.target_closing_promo_price_cents,
          product_code: "fishing",
          available: target_quantity
        )
        if target_packs.positive?
          discount = target_packs * ((price_for("fishing") * setting.target_closing_promo_quantity) - setting.target_closing_promo_price_cents)
          total -= discount
          promotions << promotion("target_closing", target_packs, discount)
        end

        best = [ total, promotions ] if total < best.first
      end

      best
    end

    # Cheapest mix of brownie tiers (e.g. 2 for R$ 10 and 3 for R$ 12) for the
    # brownies left after combos; returns [code, quantity, price, packs].
    def brownie_quantity_packs(available)
      return [] unless products.key?("brownie") && available.positive?

      unit = price_for("brownie")
      tiers = setting.brownie_promotion_tiers.select { |_code, quantity, price| price < unit * quantity }
      return [] if tiers.empty?

      best = [ [ 0, [ 0 ] * tiers.size ] ]
      (1..available).each do |count|
        cost, packs = best[count - 1]
        candidate = [ cost + unit, packs ]
        tiers.each_with_index do |(_code, quantity, price), index|
          next if quantity > count

          previous_cost, previous_packs = best[count - quantity]
          next unless previous_cost + price < candidate.first

          candidate = [ previous_cost + price, previous_packs.dup.tap { |list| list[index] += 1 } ]
        end
        best << candidate
      end

      tiers.zip(best.last.last).filter_map { |(code, quantity, price), packs| [ code, quantity, price, packs ] if packs.positive? }
    end

    def combo_available?
      setting.brownie_chocolate_combo_enabled? &&
        setting.brownie_chocolate_combo_price_cents.positive? &&
        products.key?("brownie") && products.key?("hot_chocolate")
    end

    def promotion_pack_count(enabled:, quantity:, price:, product_code:, available:)
      return 0 unless enabled && quantity.to_i > 1 && price.to_i.positive? && products.key?(product_code)
      return 0 unless price < price_for(product_code) * quantity

      available / quantity
    end

    def price_for(code)
      products.fetch(code).price_cents
    end

    def promotion(code, count, discount_cents)
      { "code" => code, "count" => count, "discount_cents" => discount_cents }
    end

    def parse_manual_total(promotional_total)
      return promotional_total if final_total_brl.blank?

      normalized = final_total_brl.to_s.strip.gsub(/\s+/, "").tr(",", ".")
      cents = (BigDecimal(normalized) * 100).round
      unless cents.positive? && cents <= promotional_total
        raise InvalidPricing, I18n.t("checkout.invalid_final_total")
      end

      cents
    rescue ArgumentError
      raise InvalidPricing, I18n.t("checkout.invalid_final_total")
    end
  end
end
