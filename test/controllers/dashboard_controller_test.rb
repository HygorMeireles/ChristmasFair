require "test_helper"

class DashboardControllerTest < ActionDispatch::IntegrationTest
  test "renders the Portuguese cashier with all products" do
    get root_url
    assert_response :success
    assert_select "[data-controller='cart']"
    assert_select ".product-card", 3
    assert_select "img.event-logo[alt='Merry Wizmas']", 1
    assert_select "img.brand-event-logo[alt='Christmas Fair']", 1
    assert_select "link[rel='icon'][href*='mister-wiz-symbol']", 1
    assert_select "h2", text: "Monte o pedido"
    assert_select "form.cash-checkout-form[action=?]", cash_checkouts_path(locale: "pt-BR")
    assert_select ".product-stage > form.order-checkout-card", 1
    assert_select ".checkout-panel .phone-ready form", 0
    assert_select ".checkout-panel .phone-ready h3", text: "Pagamento Pix"
    assert_select "input[data-cart-target='checkoutButton'][disabled]", 1
    assert_select "button[data-action='cart#confirmOrder']", text: "Confirmar pedido"
    assert_select "button[data-action='cart#cancelOrder']", text: "Cancelar pedido"
    assert_select "button[formaction=?]", pix_checkouts_path(locale: "pt-BR"), text: "Gerar QR Pix"
    assert_select "button[data-cart-target='pixMethod'].selected", text: "Pix"
    assert_select "button[data-cart-target='debitMethod']", text: "Débito"
    assert_select "button[data-cart-target='creditMethod']", text: "Crédito"
    assert_select "button[formaction=?]", card_checkouts_path(locale: "pt-BR"), text: "Pagamento aprovado"
    assert_select "form[data-action='submit->cart#submitCheckout']", 1
    assert_select "[data-cart-target='paymentState'][hidden]", 1
    assert_select "a[href=?]", fishing_tickets_path(locale: "pt-BR"), text: "Arremesso"
    assert_select "a[href=?]", financial_path(locale: "pt-BR"), text: "Financeiro"
    assert_select "a[href=?][target='_blank']", root_path(customer_display: 1, locale: "pt-BR"), text: "Tela do cliente"
    assert_select "button[data-action='display#toggle']", text: "Modo vitrine"
  end

  test "renders the English interface" do
    get root_url(locale: "en")
    assert_response :success
    assert_select "h2", text: "Build the order"
  end

  test "renders a read-only customer display mode" do
    get root_url(customer_display: 1)

    assert_response :success
    assert_select "body.customer-display-mode[data-display-customer-value='true']", 1
    assert_select "[data-controller='cart'][data-cart-display-only-value='true']", 1
    assert_select ".customer-showcase[data-cart-target='showcase']", 1
    assert_select ".customer-showcase[data-cart-target='showcase'] .showcase-product", 3
    assert_select ".customer-showcase[data-cart-target='showcase'] .product-visual", 3
    assert_select ".customer-showcase[data-cart-target='showcase'] .brownie-tray", 1
    assert_select ".customer-showcase[data-cart-target='showcase'] .thermos", 1
    assert_select ".customer-showcase[data-cart-target='showcase'] .target-game", 1
    assert_select ".product-fishing .target-character-image", 1
    assert_select ".product-fishing .target-balls", 2
    assert_select ".product-fishing .target-ball", minimum: 1
    assert_select ".product-fishing [data-cart-stock-counter][data-template]", 1
    assert_select ".product-fishing [data-cart-available-label][data-template]", 1
    assert_select "input[data-cart-target='finalTotalInput']", 1
    assert_select "input[data-cart-target='discountReason']", 1
  end

  test "customer showcase lists the active brownie and combo deals" do
    products(:brownie).update!(price_cents: 600)
    products(:hot_chocolate).update!(price_cents: 800)
    EventSetting.current.update!(
      brownie_promo_enabled: true, brownie_promo_quantity: 2, brownie_promo_price_cents: 1_000,
      brownie_promo_2_enabled: true, brownie_promo_2_quantity: 3, brownie_promo_2_price_cents: 1_200,
      brownie_chocolate_combo_enabled: true, brownie_chocolate_combo_price_cents: 1_200
    )

    get root_url(customer_display: 1)

    assert_select ".customer-showcase[data-cart-target='showcase'] .showcase-offer", 3
    assert_select ".showcase-offer h3", text: "2 brownies"
    assert_select ".showcase-offer h3", text: "3 brownies"
    assert_select ".showcase-offer.combo h3", text: "Brownie + chocolate quente"
    assert_select ".showcase-offer small", text: /economize R\$\s?6,00/
  end

  test "a sold-out product gets a red sold-out stamp and leaves the deals" do
    products(:brownie).update!(price_cents: 600)
    products(:hot_chocolate).update!(price_cents: 800)
    EventSetting.current.update!(brownie_promo_enabled: true, brownie_promo_quantity: 2, brownie_promo_price_cents: 1_000, brownie_chocolate_combo_enabled: true, brownie_chocolate_combo_price_cents: 1_200)
    products(:brownie).update!(stock_quantity: 0)

    get root_url(customer_display: 1)

    assert_select ".showcase-product.brownie.is-sold-out .sold-out-stamp", text: "Esgotado"
    assert_select ".product-card.product-brownie.is-sold-out .sold-out-stamp", text: "Esgotado"
    assert_select ".showcase-product.hot-chocolate.is-sold-out", 0
    assert_select ".showcase-offers", 0
  end

  test "customer showcase hides the deals band when no deal is active" do
    EventSetting.current.update!(brownie_promo_enabled: false, brownie_promo_2_enabled: false, brownie_chocolate_combo_enabled: false)

    get root_url(customer_display: 1)

    assert_select ".showcase-offers", 0
  end

  test "shows a dismissible payment result modal" do
    get root_url(payment: "approved")

    assert_response :success
    assert_select "dialog.payment-result-modal.approved[data-controller='payment-modal']", 1
    assert_select ".payment-result-modal h2", text: "Venda concluída!"
    assert_select "button[data-action='payment-modal#close']", 1
  end

  test "customer display returns to the showcase after a payment" do
    get root_url(payment: "approved", customer_display: 1)

    assert_response :success
    assert_select "body.customer-display-mode", 1
    assert_select "dialog.payment-result-modal", 0
    assert_select ".customer-showcase[data-cart-target='showcase']", 1
  end

  test "shows a card payment confirmation modal" do
    get root_url(payment: "card_approved")

    assert_response :success
    assert_select "dialog.payment-result-modal.card_approved", 1
    assert_select ".payment-result-modal p", text: /pagamento por aproximação/
  end
end
