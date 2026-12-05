class EventSetting < ApplicationRecord
  TEAM_NAME_FIELDS = %i[
    brownie_lead_name hot_chocolate_lead_name fishing_lead_name
    member_four_name member_five_name member_six_name member_seven_name
  ].freeze

  validates :mercado_pago_fee_basis_points, :debit_card_fee_basis_points, :credit_card_fee_basis_points,
    numericality: { only_integer: true, greater_than_or_equal_to: 0, less_than_or_equal_to: 10_000 }
  validates :brownie_promo_quantity, :brownie_promo_2_quantity, :target_closing_promo_quantity,
    numericality: { only_integer: true, greater_than: 1 }
  validates :brownie_promo_price_cents, :brownie_promo_2_price_cents, :brownie_chocolate_combo_price_cents, :target_closing_promo_price_cents,
    numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validates(*TEAM_NAME_FIELDS, length: { maximum: 80 }, allow_blank: true)
  validate :enabled_promotions_have_a_price
  validate :enabled_promotions_are_real_discounts

  def self.current
    first_or_create!(mercado_pago_fee_basis_points: 100)
  end

  def mercado_pago_fee_percent
    format("%.2f", mercado_pago_fee_basis_points.to_i / 100.0)
  end

  def mercado_pago_fee_percent=(value)
    normalized = value.to_s.strip.tr(",", ".")
    self.mercado_pago_fee_basis_points = (BigDecimal(normalized) * 100).round if normalized.present?
  rescue ArgumentError
    self.mercado_pago_fee_basis_points = nil
  end

  def debit_card_fee_percent
    format("%.2f", debit_card_fee_basis_points.to_i / 100.0)
  end

  def debit_card_fee_percent=(value)
    self.debit_card_fee_basis_points = percent_to_basis_points(value)
  end

  def credit_card_fee_percent
    format("%.2f", credit_card_fee_basis_points.to_i / 100.0)
  end

  def credit_card_fee_percent=(value)
    self.credit_card_fee_basis_points = percent_to_basis_points(value)
  end

  %i[brownie_promo_price brownie_promo_2_price brownie_chocolate_combo_price target_closing_promo_price].each do |name|
    define_method("#{name}_brl") do
      format("%.2f", public_send("#{name}_cents").to_i / 100.0)
    end

    define_method("#{name}_brl=") do |value|
      public_send("#{name}_cents=", money_to_cents(value))
    end
  end

  # Enabled brownie quantity tiers as [code, quantity, price_cents].
  def brownie_promotion_tiers
    [
      [ "brownie_quantity", brownie_promo_enabled?, brownie_promo_quantity, brownie_promo_price_cents ],
      [ "brownie_quantity_2", brownie_promo_2_enabled?, brownie_promo_2_quantity, brownie_promo_2_price_cents ]
    ].filter_map { |code, enabled, quantity, price| [ code, quantity.to_i, price.to_i ] if enabled && quantity.to_i > 1 && price.to_i.positive? }
  end

  private

  def enabled_promotions_have_a_price
    {
      brownie_promo_enabled: brownie_promo_price_cents,
      brownie_promo_2_enabled: brownie_promo_2_price_cents,
      brownie_chocolate_combo_enabled: brownie_chocolate_combo_price_cents,
      target_closing_promo_enabled: target_closing_promo_price_cents
    }.each do |enabled_field, price|
      errors.add(enabled_field, :invalid) if public_send(enabled_field) && price.to_i <= 0
    end
  end

  def enabled_promotions_are_real_discounts
    prices = Product.where(code: %w[brownie hot_chocolate fishing]).pluck(:code, :price_cents).to_h

    if brownie_promo_enabled? && prices["brownie"] && brownie_promo_price_cents.to_i >= prices["brownie"] * brownie_promo_quantity.to_i
      errors.add(:brownie_promo_price_cents, :less_than, count: prices["brownie"] * brownie_promo_quantity.to_i)
    end
    if brownie_promo_2_enabled? && prices["brownie"] && brownie_promo_2_price_cents.to_i >= prices["brownie"] * brownie_promo_2_quantity.to_i
      errors.add(:brownie_promo_2_price_cents, :less_than, count: prices["brownie"] * brownie_promo_2_quantity.to_i)
    end
    if brownie_chocolate_combo_enabled? && prices.values_at("brownie", "hot_chocolate").all?
      regular = prices["brownie"] + prices["hot_chocolate"]
      errors.add(:brownie_chocolate_combo_price_cents, :less_than, count: regular) if brownie_chocolate_combo_price_cents.to_i >= regular
    end
    if target_closing_promo_enabled? && prices["fishing"] && target_closing_promo_price_cents.to_i >= prices["fishing"] * target_closing_promo_quantity.to_i
      errors.add(:target_closing_promo_price_cents, :less_than, count: prices["fishing"] * target_closing_promo_quantity.to_i)
    end
  end

  def money_to_cents(value)
    normalized = value.to_s.strip.gsub(/\s+/, "").tr(",", ".")
    return 0 if normalized.blank?

    (BigDecimal(normalized) * 100).round
  rescue ArgumentError
    nil
  end

  def percent_to_basis_points(value)
    normalized = value.to_s.strip.tr(",", ".")
    return if normalized.blank?

    (BigDecimal(normalized) * 100).round
  rescue ArgumentError
    nil
  end
end
