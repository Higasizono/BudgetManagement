class CreateEntries < ActiveRecord::Migration[8.1]
  def change
    create_table :entries do |t|
      t.date :occurred_on, null: false
      t.string :kind, limit: 10, null: false
      t.references :category, null: false, foreign_key: { on_delete: :restrict, name: "fk_entries_category_id" }
      t.integer :amount, null: false
      t.string :memo, limit: 100

      t.timestamps
    end

    add_index :entries, [ :occurred_on, :created_at ]

    add_check_constraint :entries, "kind IN ('income', 'expense')", name: "chk_entries_kind"
    add_check_constraint :entries, "amount BETWEEN 1 AND 9999999", name: "chk_entries_amount"
    add_check_constraint :entries, "occurred_on BETWEEN '2000-01-01' AND '2099-12-31'", name: "chk_entries_occurred_on"
  end
end
