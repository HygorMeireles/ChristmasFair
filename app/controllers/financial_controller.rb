class FinancialController < ApplicationController
  def index
    paid_orders = Order.where(status: "paid")
    @gross_sales_cents = paid_orders.sum(:total_cents)
    @promotion_discounts_cents = paid_orders.sum(:promotion_discount_cents)
    @manual_discounts_cents = paid_orders.sum(:manual_discount_cents)
    @total_discounts_cents = @promotion_discounts_cents + @manual_discounts_cents
    @cash_sales_cents = paid_orders.where(payment_method: "cash").sum(:total_cents)
    @pix_sales_cents = paid_orders.where(payment_method: "pix").sum(:total_cents)
    @pix_fees_cents = paid_orders.where(payment_method: "pix").sum(:provider_fee_cents)
    @pix_net_cents = @pix_sales_cents - @pix_fees_cents
    card_orders = paid_orders.where(payment_method: %w[card_debit card_credit])
    @card_sales_cents = card_orders.sum(:total_cents)
    @card_fees_cents = card_orders.sum(:provider_fee_cents)
    @card_net_cents = @card_sales_cents - @card_fees_cents
    @net_sales_cents = @gross_sales_cents - @pix_fees_cents - @card_fees_cents
    @paid_expenses_cents = Expense.paid.sum(:amount_cents)
    @pending_expenses_cents = Expense.pending.sum(:amount_cents)
    @cash_result_cents = @cash_sales_cents - @paid_expenses_cents
    @overall_balance_cents = @net_sales_cents - @paid_expenses_cents
    @event_setting = EventSetting.current
    @reimbursements_by_member = Expense.paid.where.not(purchaser_key: [ nil, "" ]).group(:purchaser_key).sum(:amount_cents)
    @unassigned_expenses_cents = Expense.paid.where(purchaser_key: [ nil, "" ]).sum(:amount_cents)
    @profit_distribution = Financial::ProfitDistribution.new(
      profit_cents: @overall_balance_cents,
      reimbursements_by_member: @reimbursements_by_member
    )
    costed_items = OrderItem.joins(:order).where(orders: { status: "paid" }, cost_complete: true)
    @costed_revenue_cents = costed_items.sum(:line_total_cents)
    @cost_of_goods_cents = costed_items.sum(:cost_cents)
    @gross_margin_cents = @costed_revenue_cents - @cost_of_goods_cents
    @uncosted_items_count = OrderItem.joins(:order).where(orders: { status: "paid" }, cost_complete: false).sum(:quantity)
    @sales_by_product = sales_by_product
    @sales_history = Pagination.new(paid_orders.includes(:order_items).order(paid_at: :desc, id: :desc), page: params[:page])
    @expenses = Expense.includes(:receipt).recent_first
    @receipts = Receipt.includes(:expenses, file_attachment: :blob).recent_first
    @unattached_expenses = @expenses.select { |expense| expense.receipt_id.nil? }
    @expense = Expense.new(quantity: 1, discount_cents: 0, incurred_on: Date.current, status: "paid", paid_on: Date.current)
    @receipt = Receipt.new(issued_on: Date.current)
  end

  private

  def sales_by_product
    totals = OrderItem.joins(:order)
      .where(orders: { status: "paid" })
      .group(:product_code)
      .pluck(:product_code, Arel.sql("SUM(quantity)"), Arel.sql("SUM(line_total_cents)"))

    products = Product.where(code: totals.map(&:first)).index_by(&:code)
    totals.map do |code, quantity, revenue_cents|
      { code:, quantity:, revenue_cents:, product: products[code] }
    end
  end
end
