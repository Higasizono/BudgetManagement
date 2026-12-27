require "rails_helper"

RSpec.describe "GET /api/entries", type: :request do
  let(:food) { Category.create!(kind: "expense", name: "食費", position: 1) }
  let(:salary) { Category.create!(kind: "income", name: "給与", position: 1) }

  def create_entry(occurred_on, category, amount, memo = nil)
    Entry.create!(occurred_on: occurred_on, kind: category.kind, category: category, amount: amount, memo: memo)
  end

  context "month が正しいとき" do
    it "その月の明細を、日付の新しい順で返す" do
      lunch = create_entry(Date.new(2026, 12, 9), food, 1200, "ランチ")
      pay = create_entry(Date.new(2026, 12, 25), salary, 250_000)
      create_entry(Date.new(2026, 11, 30), food, 500)
      create_entry(Date.new(2027, 1, 1), food, 700)

      get "/api/entries", params: { month: "2026-12" }

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body).to eq([
        { "id" => pay.id, "occurred_on" => "2026-12-25", "kind" => "income", "category_id" => salary.id,
          "category_name" => "給与", "amount" => 250_000, "memo" => nil },
        { "id" => lunch.id, "occurred_on" => "2026-12-09", "kind" => "expense", "category_id" => food.id,
          "category_name" => "食費", "amount" => 1200, "memo" => "ランチ" }
      ])
    end

    it "明細が無い月は空の配列を返す" do
      get "/api/entries", params: { month: "2026-12" }

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body).to eq([])
    end

    it "範囲の端（2000-01 と 2099-12）も指定できる" do
      %w[2000-01 2099-12].each do |month|
        get "/api/entries", params: { month: month }

        expect(response).to have_http_status(:ok)
      end
    end
  end

  context "month が無い・不正なとき" do
    [ nil, "", "2026-13", "2026-00", "2026-1", "202612", "abc", "1999-12", "2100-01" ].each do |month|
      it "month=#{month.inspect} は 400 とエラーメッセージを返す" do
        get "/api/entries", params: { month: month }.compact

        expect(response).to have_http_status(:bad_request)
        expect(response.parsed_body).to eq("error" => "month は YYYY-MM 形式（2000-01〜2099-12）で指定してください")
      end
    end
  end
end
