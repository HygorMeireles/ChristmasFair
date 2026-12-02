class AddSeventhMemberAndPurchaserToExpenses < ActiveRecord::Migration[8.0]
  def change
    add_column :event_settings, :member_seven_name, :string
    add_column :expenses, :purchaser_key, :string
    add_index :expenses, :purchaser_key
  end
end
