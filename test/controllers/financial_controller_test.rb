require "test_helper"

class FinancialControllerTest < ActionDispatch::IntegrationTest
  setup do
    brownie = products(:brownie)
    brownie.update!(stock_quantity: 0)
    Inventory::CreateStockBatch.call(
      product: brownie,
      description: "Costed tray",
      quantity: 10,
      total_cost_brl: "4.00",
      received_on: Date.current.to_s,
      register_expense: false
    )
    Checkout::CompleteCashSale.call(
      quantities: { brownie: 2 },
      amount_received_brl: "10.00",
      checkout_token: SecureRandom.uuid
    )
    Expense.create!(
      description: "Ingredients",
      category: "ingredients",
      amount_cents: 400,
      incurred_on: Date.current,
      status: "paid",
      paid_on: Date.current,
      purchaser_key: "brownie_lead_name"
    )
    Expense.create!(
      description: "Decoration",
      category: "decoration",
      amount_cents: 200,
      incurred_on: Date.current,
      status: "pending"
    )
  end

  test "shows sales expenses and the resulting cash balance" do
    get financial_url

    assert_response :success
    assert_select ".financial-overview article", 5
    assert_select ".financial-metrics article", 6
    assert_select ".financial-metrics strong", text: "R$10,00"
    assert_select ".financial-overview strong", text: "R$4,00"
    assert_select ".financial-overview strong", text: "R$6,00"
    assert_select ".financial-metrics strong", text: "R$2,00"
    assert_select ".financial-metrics", text: /Margem bruta/, count: 0
    assert_select ".performance-list", /2 itens vendidos/
    assert_select ".finance-table tbody tr", 1
    assert_select ".expense-list article", 2
    assert_select "details.expense-management", 2
    assert_select "details.receipt-management", 1
    assert_select ".profit-distribution-card", 1
    assert_select ".distribution-list article", 7
    assert_select ".distribution-total", text: "R$6,00"
    assert_select ".distribution-list article:first-child", /Reembolso: R\$4,00/
  end

  test "sales by product add up to gross sales after discounts" do
    Checkout::CompleteCashSale.call(
      quantities: { brownie: 1, fishing: 1 },
      amount_received_brl: "10.00",
      final_total_brl: "10.00",
      discount_reason: "Cortesia",
      checkout_token: SecureRandom.uuid
    )
    order = Order.order(:id).last
    gross = Order.where(status: "paid").sum(:total_cents)
    assert order.manual_discount_cents.positive?

    get financial_url

    shown = css_select(".performance-list b").sum { |node| node.text.delete("^0-9").to_i }
    assert_equal gross, shown
  end

  test "sales history lists every sale in pages of twenty" do
    24.times { |index| create_sale("H#{index}", paid_at: (index + 1).hours.ago) } # mais a venda do setup: 25

    get financial_url
    assert_select "turbo-frame#sales-history .finance-table tbody tr", 20
    assert_select ".sales-history-range", text: "Vendas 1–20 de 25"
    assert_select ".sales-history-items", text: "2× Brownie"
    assert_select ".pagination .current", text: "1"
    assert_select ".pagination a[rel='next'][href=?]", financial_path(page: 2, locale: "pt-BR")
    assert_select ".pagination a[rel='prev']", 0

    get financial_url(page: 2)
    assert_select ".finance-table tbody tr", 5
    assert_select ".finance-table tbody tr:last-child strong", text: "#H23"
    assert_select ".sales-history-range", text: "Vendas 21–25 de 25"
    assert_select ".pagination a[rel='next']", 0
  end

  test "sales history ignores invalid pages and unpaid orders" do
    21.times { |index| create_sale("P#{index}") }
    create_sale("CANCELADO", status: "cancelled")

    { "0" => "1", "-3" => "1", "abc" => "1", "999999999999" => "2" }.each do |page, shown|
      get financial_url(page:)
      assert_response :success
      assert_select ".pagination .current", text: shown
    end
    get financial_url(page: { x: 1 })
    assert_select ".sales-history-range", text: "Vendas 1–20 de 22"
    assert_select ".finance-table", text: /CANCELADO/, count: 0
  end

  test "sales history has no page links when everything fits in one page" do
    get financial_url

    assert_select ".finance-table tbody tr", 1
    assert_select ".pagination", 0
  end

  private

  def create_sale(number, status: "paid", paid_at: Time.current)
    Order.create!(
      number:, status:, paid_at:, checkout_token: SecureRandom.uuid, payment_method: "cash",
      total_cents: 500, amount_received_cents: 500, change_cents: 0
    )
  end
end
