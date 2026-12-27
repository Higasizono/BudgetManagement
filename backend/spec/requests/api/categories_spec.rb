require "rails_helper"

RSpec.describe "GET /api/categories", type: :request do
  it "カテゴリを支出 → 収入の順、表示順で返す" do
    Category.create!(kind: "income", name: "給与", position: 1)
    Category.create!(kind: "expense", name: "日用品", position: 2)
    food = Category.create!(kind: "expense", name: "食費", position: 1)

    get "/api/categories"

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.map { |c| c["name"] }).to eq(%w[食費 日用品 給与])
    expect(response.parsed_body.first).to eq(
      "id" => food.id, "kind" => "expense", "name" => "食費", "position" => 1
    )
  end

  it "カテゴリが無ければ空の配列を返す" do
    get "/api/categories"

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to eq([])
  end
end
