require "rails_helper"

RSpec.describe Entry, type: :model do
  let(:food) { Category.create!(kind: "expense", name: "食費", position: 1) }
  let(:salary) { Category.create!(kind: "income", name: "給与", position: 1) }

  def build_entry(**attrs)
    Entry.new({ occurred_on: Date.new(2026, 12, 1), kind: "expense", category: food, amount: 1200 }.merge(attrs))
  end

  it "必要な項目がそろっていれば有効" do
    expect(build_entry).to be_valid
  end

  it "金額は 1〜9,999,999 の整数" do
    expect(build_entry(amount: 0)).to be_invalid
    expect(build_entry(amount: 1)).to be_valid
    expect(build_entry(amount: 9_999_999)).to be_valid
    expect(build_entry(amount: 10_000_000)).to be_invalid
    expect(build_entry(amount: 1.5)).to be_invalid
  end

  it "日付は 2000-01-01〜2099-12-31" do
    expect(build_entry(occurred_on: nil)).to be_invalid
    expect(build_entry(occurred_on: Date.new(1999, 12, 31))).to be_invalid
    expect(build_entry(occurred_on: Date.new(2099, 12, 31))).to be_valid
    expect(build_entry(occurred_on: Date.new(2100, 1, 1))).to be_invalid
  end

  it "収支区分とカテゴリの収支区分が一致しないと無効" do
    entry = build_entry(kind: "expense", category: salary)

    expect(entry).to be_invalid
    expect(entry.errors[:category]).to include("収支区分に合ったカテゴリを選択してください")
  end

  it "メモは前後の空白を除き、空なら nil にする" do
    expect(build_entry(memo: "  ランチ  ").memo).to eq("ランチ")
    expect(build_entry(memo: "   ").memo).to be_nil
  end

  it "メモは 100 文字まで" do
    expect(build_entry(memo: "あ" * 100)).to be_valid
    expect(build_entry(memo: "あ" * 101)).to be_invalid
  end

  describe "スコープ" do
    it ".in_month はその月の 1 日〜末日の明細だけを返す" do
      inside = [ Date.new(2026, 12, 1), Date.new(2026, 12, 31) ].map { |d| build_entry(occurred_on: d).tap(&:save!) }
      [ Date.new(2026, 11, 30), Date.new(2027, 1, 1) ].each { |d| build_entry(occurred_on: d).save! }

      expect(Entry.in_month(Date.new(2026, 12, 1))).to match_array(inside)
    end

    it ".latest_first は日付の新しい順、同じ日付は登録の新しい順に並べる" do
      older = build_entry(occurred_on: Date.new(2026, 12, 5)).tap(&:save!)
      first_on_10th = build_entry(occurred_on: Date.new(2026, 12, 10)).tap(&:save!)
      second_on_10th = build_entry(occurred_on: Date.new(2026, 12, 10)).tap(&:save!)

      expect(Entry.latest_first).to eq([ second_on_10th, first_on_10th, older ])
    end
  end
end
