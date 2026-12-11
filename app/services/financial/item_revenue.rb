module Financial
  # Distribui o valor realmente pago de um pedido entre os seus itens, para que
  # a soma por produto sempre bata com as vendas brutas. Cada promoção sai dos
  # produtos que ela cobre; o desconto manual é rateado entre todos.
  class ItemRevenue
    PROMOTION_PRODUCTS = {
      "brownie_quantity" => %w[brownie],
      "brownie_quantity_2" => %w[brownie],
      "brownie_chocolate_combo" => %w[brownie hot_chocolate],
      "target_closing" => %w[fishing]
    }.freeze

    def self.call(order)
      new(order).call
    end

    def initialize(order)
      @order = order
      @items = order.order_items.sort_by(&:id)
    end

    # { order_item_id => centavos }
    def call
      return {} if items.empty?

      weights = promotional_totals
      weights = items.map { 1r } unless weights.sum.positive?
      exact = weights.map { |weight| order.total_cents * weight / weights.sum }
      cents = exact.map(&:floor)
      largest_remainders = exact.each_index.sort_by { |index| [ cents[index] - exact[index], index ] }
      largest_remainders.first(order.total_cents - cents.sum).each { |index| cents[index] += 1 }

      items.map(&:id).zip(cents).to_h
    end

    private

    attr_reader :order, :items

    def promotional_totals
      totals = items.map { |item| item.line_total_cents.to_r }
      Array(order.applied_promotions).each do |promotion|
        codes = PROMOTION_PRODUCTS.fetch(promotion["code"], [])
        covered = items.each_index.select { |index| items[index].product_code.in?(codes) }
        base = covered.sum { |index| items[index].unit_price_cents }
        next unless base.positive?

        covered.each do |index|
          totals[index] -= promotion["discount_cents"].to_i * Rational(items[index].unit_price_cents, base)
        end
      end
      totals.map { |total| [ total, 0r ].max }
    end
  end
end
