require "rails_helper"

RSpec.describe Budget, type: :model do
  def build_budget(**attrs)
    Budget.new({ target_month: Date.new(2026, 12, 1), amount: 200_000 }.merge(attrs))
  end

  it "対象年月と金額があれば有効" do
    expect(build_budget).to be_valid
  end

  it "対象年月は、その月の 1 日にそろえる" do
    expect(build_budget(target_month: Date.new(2026, 12, 28)).target_month).to eq(Date.new(2026, 12, 1))
  end

  it "対象年月は 2000年1月〜2099年12月" do
    expect(build_budget(target_month: Date.new(2000, 1, 1))).to be_valid
    expect(build_budget(target_month: Date.new(2099, 12, 1))).to be_valid

    [ nil, Date.new(1999, 12, 1), Date.new(2100, 1, 1) ].each do |month|
      budget = build_budget(target_month: month)
      expect(budget).to be_invalid
      expect(budget.errors[:target_month]).to eq([ "対象の月が正しくありません" ])
    end
  end

  it "同じ月の予算は 1 件だけ" do
    build_budget.save!

    expect(build_budget).to be_invalid
    expect { build_budget.save!(validate: false) }.to raise_error(ActiveRecord::RecordNotUnique)
  end

  it "金額は 1〜9,999,999 の整数" do
    [ 1, 9_999_999, "200000" ].each { |amount| expect(build_budget(amount: amount)).to be_valid }

    [ nil, "", 0, -1, 10_000_000, "1.5", "abc", "1,200" ].each do |amount|
      budget = build_budget(amount: amount)
      expect(budget).to be_invalid
      expect(budget.errors[:amount]).to eq([ "予算は 1〜9,999,999 円の整数で入力してください" ])
    end
  end
end
