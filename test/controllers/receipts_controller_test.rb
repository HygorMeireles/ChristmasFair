require "test_helper"

class ReceiptsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @first_expense = create_expense("Brownie ingredients")
    @second_expense = create_expense("Packaging")
  end

  test "attaches one receipt to multiple expenses" do
    assert_difference [ "Receipt.count", "ActiveStorage::Attachment.count" ], 1 do
      post receipts_url, params: {
        receipt: {
          merchant_name: "Christmas Market",
          issued_on: Date.current,
          notes: "Single purchase",
          file: fixture_file_upload("receipt.pdf", "application/pdf"),
          expense_ids: [ @first_expense.id, @second_expense.id ]
        }
      }
    end

    receipt = Receipt.last
    assert_equal receipt, @first_expense.reload.receipt
    assert_equal receipt, @second_expense.reload.receipt
    assert_redirected_to financial_url(locale: "pt-BR")
  end

  test "does not attach an expense that already belongs to another receipt" do
    existing = create_receipt
    @first_expense.update!(receipt: existing)

    assert_no_difference "Receipt.count" do
      post receipts_url, params: {
        receipt: {
          issued_on: Date.current,
          file: fixture_file_upload("receipt.pdf", "application/pdf"),
          expense_ids: [ @first_expense.id, @second_expense.id ]
        }
      }
    end

    assert_nil @second_expense.reload.receipt
    assert_redirected_to financial_url(locale: "pt-BR")
  end

  test "serves the receipt file through an authenticated endpoint" do
    receipt = create_receipt

    get receipt_url(receipt)

    assert_response :success
    assert_equal "application/pdf", response.media_type
    assert_match "%PDF", response.body
  end

  private

  def create_expense(description)
    Expense.create!(
      description:,
      category: "other",
      amount_cents: 1_000,
      incurred_on: Date.current,
      status: "pending"
    )
  end

  def create_receipt
    receipt = Receipt.new(issued_on: Date.current)
    receipt.file.attach(
      io: StringIO.new("%PDF-1.4 test"),
      filename: "receipt.pdf",
      content_type: "application/pdf"
    )
    receipt.save!
    receipt
  end
end
