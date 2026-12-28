require "rails_helper"

RSpec.describe MonthlySummary do
  let(:food) { Category.create!(kind: "expense", name: "食費", position: 1) }
  let(:salary) { Category.create!(kind: "income", name: "給与", position: 1) }

  def create_entry(date, category, amount)
    Entry.create!(occurred_on: date, kind: category.kind, category: category, amount: amount)
  end

  subject(:summary) { described_class.new(Date.new(2026, 12, 1)) }

  it "収入合計・支出合計・収支を返す" do
    create_entry("2026-12-25", salary, 250_000)
    create_entry("2026-12-10", salary, 300_000)
    create_entry("2026-12-03", food, 3_480)
    create_entry("2026-12-28", food, 860)

    expect(summary).to have_attributes(income: 550_000, expense: 4_340, balance: 545_660)
  end

  it "その月の 1 日〜末日だけを合計する" do
    create_entry("2026-11-30", food, 1)
    create_entry("2026-12-01", food, 10)
    create_entry("2026-12-31", food, 100)
    create_entry("2027-01-01", food, 1_000)

    expect(summary.expense).to eq(110)
  end

  it "明細がなければ、すべて 0 を返す" do
    expect(summary).to have_attributes(income: 0, expense: 0, balance: 0)
  end

  it "支出だけなら、収支はマイナスになる" do
    create_entry("2026-12-03", food, 1_200)

    expect(summary).to have_attributes(income: 0, expense: 1_200, balance: -1_200)
  end

  it "合計が 1 件あたりの上限を超えても計算できる" do
    300.times { create_entry("2026-12-03", food, 9_999_999) }

    expect(summary.expense).to eq(2_999_999_700)
  end

  describe "#expenses_by_category" do
    let(:rent) { Category.create!(kind: "expense", name: "住居費", position: 2) }
    let(:transport) { Category.create!(kind: "expense", name: "交通費", position: 3) }

    def result
      summary.expenses_by_category.map { |row| row.values_at(:name, :amount) }
    end

    it "カテゴリごとに合計し、金額の大きい順に返す" do
      create_entry("2026-12-03", food, 3_000)
      create_entry("2026-12-28", food, 1_000)
      create_entry("2026-12-05", rent, 80_000)

      expect(summary.expenses_by_category).to eq(
        [ { category_id: rent.id, name: "住居費", amount: 80_000 },
          { category_id: food.id, name: "食費", amount: 4_000 } ]
      )
    end

    it "収入・ほかの月の明細・支出のないカテゴリは含めない" do
      transport
      create_entry("2026-12-25", salary, 250_000)
      create_entry("2026-11-30", rent, 80_000)
      create_entry("2027-01-01", rent, 80_000)
      create_entry("2026-12-01", food, 10)
      create_entry("2026-12-31", food, 100)

      expect(result).to eq([ [ "食費", 110 ] ])
    end

    it "金額が同じときは、カテゴリの登録順に返す" do
      [ food, rent, transport ].reverse_each { |category| create_entry("2026-12-03", category, 500) }

      expect(result.map(&:first)).to eq(summary.expenses_by_category.sort_by { |row| row[:category_id] }.pluck(:name))
    end

    it "合計すると支出合計と一致する" do
      create_entry("2026-12-03", food, 333)
      create_entry("2026-12-03", rent, 667)

      expect(summary.expenses_by_category.sum { |row| row[:amount] }).to eq(summary.expense)
    end

    it "支出がなければ空の配列を返す" do
      expect(summary.expenses_by_category).to eq([])
    end
  end
end
