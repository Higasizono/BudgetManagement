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
end
