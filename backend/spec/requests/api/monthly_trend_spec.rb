require "rails_helper"

RSpec.describe "GET /api/monthly_trend", type: :request do
  it "指定した月までの 6 か月分を、古い順に整数で返す" do
    food = Category.create!(kind: "expense", name: "食費", position: 1)
    salary = Category.create!(kind: "income", name: "給与", position: 1)
    Entry.create!(occurred_on: "2026-12-25", kind: "income", category: salary, amount: 250_000)
    Entry.create!(occurred_on: "2026-12-28", kind: "expense", category: food, amount: 1_200)

    get "/api/monthly_trend", params: { month: "2026-12" }

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.size).to eq(6)
    expect(response.parsed_body.first).to eq("month" => "2026-07", "income" => 0, "expense" => 0, "balance" => 0)
    expect(response.parsed_body.last).to eq(
      "month" => "2026-12", "income" => 250_000, "expense" => 1_200, "balance" => 248_800
    )
  end

  it "month が無い・不正なときは 400 を返す" do
    [ nil, "2026-13", "2026/12", "1999-12", "2100-01" ].each do |month|
      get "/api/monthly_trend", params: { month: month }.compact

      expect(response).to have_http_status(:bad_request)
      expect(response.parsed_body).to have_key("error")
    end
  end
end
