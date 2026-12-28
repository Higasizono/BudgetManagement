require "rails_helper"

RSpec.describe "GET /api/summary", type: :request do
  it "指定した月の収入合計・支出合計・収支・カテゴリ別の支出合計を、整数で返す" do
    food = Category.create!(kind: "expense", name: "食費", position: 1)
    salary = Category.create!(kind: "income", name: "給与", position: 1)
    Entry.create!(occurred_on: "2026-12-25", kind: "income", category: salary, amount: 250_000)
    Entry.create!(occurred_on: "2026-12-28", kind: "expense", category: food, amount: 1_200)

    get "/api/summary", params: { month: "2026-12" }

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to eq(
      "income" => 250_000, "expense" => 1_200, "balance" => 248_800,
      "expenses_by_category" => [ { "category_id" => food.id, "name" => "食費", "amount" => 1_200 } ]
    )
  end

  it "明細がない月は、合計はすべて 0、カテゴリ別は空の配列を返す" do
    get "/api/summary", params: { month: "2026-12" }

    expect(response.parsed_body).to eq("income" => 0, "expense" => 0, "balance" => 0, "expenses_by_category" => [])
  end

  it "month が無い・不正なときは 400 を返す" do
    [ nil, "2026-13", "2026/12", "1999-12", "2100-01" ].each do |month|
      get "/api/summary", params: { month: month }.compact

      expect(response).to have_http_status(:bad_request)
      expect(response.parsed_body).to have_key("error")
    end
  end
end
