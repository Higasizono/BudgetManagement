require "rails_helper"

RSpec.describe MonthlyTrend do
  let(:food) { Category.create!(kind: "expense", name: "食費", position: 1) }
  let(:salary) { Category.create!(kind: "income", name: "給与", position: 1) }

  def create_entry(date, category, amount)
    Entry.create!(occurred_on: date, kind: category.kind, category: category, amount: amount)
  end

  def rows(year, month)
    described_class.new(Date.new(year, month, 1)).rows
  end

  it "月ごとに収入・支出を合計し、収支とあわせて返す" do
    create_entry("2026-11-10", food, 1_000)
    create_entry("2026-12-03", food, 3_000)
    create_entry("2026-12-28", food, 500)
    create_entry("2026-12-25", salary, 250_000)

    expect(rows(2026, 12).last(2)).to eq(
      [ { month: "2026-11", income: 0, expense: 1_000, balance: -1_000 },
        { month: "2026-12", income: 250_000, expense: 3_500, balance: 246_500 } ]
    )
  end

  it "指定した月を最後に、年をまたいで 6 か月分を古い順に返す" do
    expect(rows(2027, 2).pluck(:month)).to eq(%w[2026-09 2026-10 2026-11 2026-12 2027-01 2027-02])
  end

  it "明細がない月も 0 円で返す" do
    expect(rows(2026, 12)).to all(include(income: 0, expense: 0, balance: 0))
  end

  it "6 か月の範囲の外にある明細は含めない" do
    create_entry("2026-06-30", food, 1)
    create_entry("2026-07-01", food, 10)
    create_entry("2026-12-31", food, 100)
    create_entry("2027-01-01", food, 1_000)

    expect(rows(2026, 12).pluck(:expense)).to eq([ 10, 0, 0, 0, 0, 100 ])
  end

  it "登録できる範囲より前の月も 0 円で返す" do
    expect(rows(2000, 1).first).to eq(month: "1999-08", income: 0, expense: 0, balance: 0)
  end
end
