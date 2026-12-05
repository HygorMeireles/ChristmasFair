class DashboardController < ApplicationController
  def index
    @products = Product.active.display_order
    @event_setting = EventSetting.current
    @checkout_token = SecureRandom.uuid
    # A tela do cliente volta direto para a vitrine; o aviso fica só no caixa.
    @payment_result = params[:payment].presence_in(%w[approved card_approved failed expired cancelled]) unless customer_display?
  end
end
