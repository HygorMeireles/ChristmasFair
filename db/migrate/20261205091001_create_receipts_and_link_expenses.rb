class CreateReceiptsAndLinkExpenses < ActiveRecord::Migration[8.1]
  def change
    create_table :receipts do |t|
      t.string :merchant_name
      t.date :issued_on, null: false
      t.text :notes

      t.timestamps
    end

    add_reference :expenses, :receipt, foreign_key: { on_delete: :nullify }, index: true
  end
end
