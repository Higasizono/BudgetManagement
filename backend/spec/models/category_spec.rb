require "rails_helper"

RSpec.describe Category, type: :model do
  it "収支区分・名前・表示順があれば有効" do
    expect(Category.new(kind: "expense", name: "食費", position: 1)).to be_valid
  end

  it "収支区分は income / expense のどちらか" do
    expect(Category.new(kind: "other", name: "食費", position: 1)).to be_invalid
  end

  it "同じ収支区分の中で名前は重複できない" do
    Category.create!(kind: "expense", name: "その他", position: 9)

    expect(Category.new(kind: "expense", name: "その他", position: 10)).to be_invalid
    expect(Category.new(kind: "income", name: "その他", position: 4)).to be_valid
  end

  describe ".ordered" do
    it "支出 → 収入の順に、表示順で並べる" do
      salary = Category.create!(kind: "income", name: "給与", position: 1)
      daily = Category.create!(kind: "expense", name: "日用品", position: 2)
      food = Category.create!(kind: "expense", name: "食費", position: 1)

      expect(Category.ordered).to eq([ food, daily, salary ])
    end
  end
end
