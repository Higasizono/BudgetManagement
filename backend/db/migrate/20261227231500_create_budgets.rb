class CreateBudgets < ActiveRecord::Migration[8.1]
  def change
    create_table :budgets do |t|
      t.date :target_month, null: false
      t.integer :amount, null: false

      t.timestamps
    end

    add_index :budgets, :target_month, unique: true
    add_check_constraint :budgets, "DAY(target_month) = 1", name: "chk_budgets_target_month_first_day"
    add_check_constraint :budgets, "target_month BETWEEN '2000-01-01' AND '2099-12-01'", name: "chk_budgets_target_month_range"
    add_check_constraint :budgets, "amount BETWEEN 1 AND 9999999", name: "chk_budgets_amount"
  end
end
