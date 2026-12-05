require "test_helper"

class ReceiptTest < ActiveSupport::TestCase
  test "accepts one file and multiple expenses" do
    receipt = Receipt.new(merchant_name: "Market", issued_on: Date.current)
    receipt.file.attach(
      io: StringIO.new("%PDF-1.4 test"),
      filename: "receipt.pdf",
      content_type: "application/pdf"
    )

    assert_predicate receipt, :valid?
    receipt.save!

    first = create_expense("Chocolate")
    second = create_expense("Cups")
    first.update!(receipt:)
    second.update!(receipt:)

    assert_equal [ first.id, second.id ].sort, receipt.expense_ids.sort
    assert_equal receipt, first.reload.receipt
  end

  test "rejects a receipt without an attached file" do
    receipt = Receipt.new(issued_on: Date.current)

    assert_not receipt.valid?
    assert receipt.errors.of_kind?(:file, :blank)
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
end
