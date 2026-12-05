class Webhooks::MercadoPagoController < ApplicationController
  skip_forgery_protection
  skip_before_action :require_authentication
  before_action :verify_signature!

  def create
    resource_id = params.dig(:data, :id).to_s
    return head :ok unless params[:type] == "order" && resource_id.present?

    event = PaymentEvent.create_or_find_by!(event_key: event_key) do |record|
      record.resource_id = resource_id
      record.payload = request.request_parameters
    end
    ProcessMercadoPagoOrderJob.perform_later(resource_id, event.id) unless event.processed_at?
    head :ok
  end

  private

  # Mercado Pago signs "id:[data.id];request-id:[x-request-id];ts:[ts];" using
  # the data.id from the notification URL, lowercased when it is alphanumeric
  # (order ids such as ORD01... arrive uppercase in the body).
  def verify_signature!
    signature = request.headers["x-signature"].to_s
    request_id = request.headers["x-request-id"].to_s
    timestamp = signature[/ts=(\d+)/, 1]
    provided = signature[/v1=([a-f0-9]+)/, 1]
    secret = webhook_secret

    if [ request_id, timestamp, provided, secret ].any?(&:blank?) || signed_data_ids.empty?
      return reject_notification("missing signature data")
    end

    epoch = timestamp.to_i
    epoch /= 1000 if epoch > 10_000_000_000
    return reject_notification("stale timestamp") unless Time.at(epoch).between?(10.minutes.ago, 10.minutes.from_now)

    valid = signed_data_ids.any? do |data_id|
      manifest = "id:#{data_id};request-id:#{request_id};ts:#{timestamp};"
      ActiveSupport::SecurityUtils.secure_compare(OpenSSL::HMAC.hexdigest("SHA256", secret, manifest), provided)
    end
    reject_notification("signature mismatch") unless valid
  end

  def signed_data_ids
    @signed_data_ids ||= [ request.query_parameters["data.id"], params.dig(:data, :id) ]
      .map(&:to_s).reject(&:blank?).flat_map { |id| [ id.downcase, id ] }.uniq
  end

  def reject_notification(reason)
    Rails.logger.warn("Mercado Pago webhook rejected: #{reason} (data.id=#{params.dig(:data, :id)})")
    head :unauthorized
  end

  def webhook_secret
    ENV["MERCADO_PAGO_WEBHOOK_SECRET"].presence || Rails.application.credentials.dig(:mercado_pago, :webhook_secret)
  end

  def event_key
    "#{params[:id]}:#{params[:action]}:#{params.dig(:data, :id)}"
  end
end
