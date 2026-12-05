class ReceiptsController < ApplicationController
  def create
    expense_ids = Array(receipt_params.delete(:expense_ids)).compact_blank.uniq
    raise ActiveRecord::RecordInvalid, Receipt.new if expense_ids.empty?

    Receipt.transaction do
      expenses = Expense.lock.where(id: expense_ids).to_a
      if expenses.length != expense_ids.length || expenses.any?(&:receipt_id?)
        redirect_to financial_path, alert: t("receipts.expenses_unavailable")
        return
      end

      receipt = Receipt.create!(receipt_params)
      expenses.each { |expense| expense.update!(receipt:) }
    end

    redirect_to financial_path, notice: t("receipts.created")
  rescue ActiveRecord::RecordInvalid => error
    message = error.record.errors.full_messages.to_sentence.presence || t("receipts.select_expense")
    redirect_to financial_path, alert: message
  end

  def show
    receipt = Receipt.find(params[:id])
    raise ActiveRecord::RecordNotFound unless receipt.file.attached?

    send_data receipt.file.download,
      filename: receipt.file.filename.to_s,
      type: receipt.file.content_type,
      disposition: "inline"
  end

  private

  def receipt_params
    params.require(:receipt).permit(:merchant_name, :issued_on, :notes, :file, expense_ids: [])
  end
end
