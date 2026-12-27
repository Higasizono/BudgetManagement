class CreateCategories < ActiveRecord::Migration[8.1]
  def change
    create_table :categories do |t|
      t.string :kind, limit: 10, null: false
      t.string :name, limit: 20, null: false
      t.integer :position, null: false

      t.timestamps
    end

    add_index :categories, [ :kind, :name ], unique: true
    add_index :categories, [ :kind, :position ], unique: true

    add_check_constraint :categories, "kind IN ('income', 'expense')", name: "chk_categories_kind"
    add_check_constraint :categories, "position >= 1", name: "chk_categories_position"
  end
end
