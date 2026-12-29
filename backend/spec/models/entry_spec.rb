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
    expect(entry.errors[:category_id]).to eq([ "収支区分に合ったカテゴリを選択してください" ])
  end

  it "メモは前後の空白を除き、空なら nil にする" do
    expect(build_entry(memo: "  ランチ  ").memo).to eq("ランチ")
    expect(build_entry(memo: "   ").memo).to be_nil
  end

  it "メモの前後の全角の空白も除き、途中の空白は残す" do
    expect(build_entry(memo: "　 友人と　ランチ 　").memo).to eq("友人と　ランチ")
    expect(build_entry(memo: "　　").memo).to be_nil
  end

  it "メモは 100 文字まで" do
    expect(build_entry(memo: "あ" * 100)).to be_valid
    expect(build_entry(memo: "あ" * 101)).to be_invalid
  end

  describe "エラーメッセージ（機能要件 2-1）" do
    def messages_for(**attrs)
      entry = build_entry(**attrs)
      entry.valid?
      entry.errors.to_hash
    end

    it "日付が空なら「日付を入力してください」" do
      expect(messages_for(occurred_on: "")[:occurred_on]).to eq([ "日付を入力してください" ])
    end

    it "実在しない日付・範囲外の日付なら「日付が正しくありません」" do
      %w[2026-02-30 abc 1999-12-31 2100-01-01].each do |date|
        expect(messages_for(occurred_on: date)[:occurred_on]).to eq([ "日付が正しくありません" ])
      end
    end

    it "収支区分が空・不正なら「収支区分を選択してください」" do
      [ nil, "", "other" ].each do |kind|
        expect(messages_for(kind: kind)[:kind]).to eq([ "収支区分を選択してください" ])
      end
    end

    it "収支区分が不正なときは、カテゴリの不一致のエラーは出さない" do
      expect(messages_for(kind: "other")).not_to have_key(:category_id)
    end

    it "カテゴリが空・存在しないなら「カテゴリを選択してください」" do
      expect(messages_for(category: nil)[:category_id]).to eq([ "カテゴリを選択してください" ])
      expect(messages_for(category: nil, category_id: 0)[:category_id]).to eq([ "カテゴリを選択してください" ])
    end

    it "金額が空なら「金額を入力してください」" do
      [ nil, "" ].each do |amount|
        expect(messages_for(amount: amount)[:amount]).to eq([ "金額を入力してください" ])
      end
    end

    it "金額が整数でない・範囲外なら「金額は 1〜9,999,999 円の整数で入力してください」" do
      [ "0", "10000000", "1.5", "abc", "-1", "1,200" ].each do |amount|
        expect(messages_for(amount: amount)[:amount]).to eq([ "金額は 1〜9,999,999 円の整数で入力してください" ])
      end
    end

    it "金額は文字列の整数でも受け付ける" do
      expect(build_entry(amount: "1200")).to be_valid
    end

    it "メモが 101 文字以上なら「メモは 100 文字以内で入力してください」" do
      expect(messages_for(memo: "あ" * 101)[:memo]).to eq([ "メモは 100 文字以内で入力してください" ])
    end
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
