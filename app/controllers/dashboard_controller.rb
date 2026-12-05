class DashboardController < ApplicationController
  def index
    @products = Product.active.display_order
    @event_setting = EventSetting.current
    @checkout_token = SecureRandom.uuid
    @payment_result = params[:payment].presence_in(%w[approved card_approved failed expired cancelled])
  end
end
