require "rails_helper"

RSpec.describe "DELETE /api/entries/:id", type: :request do
  let!(:food) { Category.create!(kind: "expense", name: "食費", position: 1) }
  let!(:entry) { Entry.create!(occurred_on: "2026-12-28", kind: "expense", category: food, amount: 1200) }
  let!(:other) { Entry.create!(occurred_on: "2026-12-28", kind: "expense", category: food, amount: 860) }

  it "指定した明細だけを削除し、204（本文なし）を返す" do
    delete "/api/entries/#{entry.id}"

    expect(response).to have_http_status(:no_content)
    expect(response.body).to be_empty
    expect(Entry.all).to eq([ other ])
    expect(Category.exists?(food.id)).to be(true)
  end

  it "明細が無ければ 404 を返し、何も削除しない" do
    expect { delete "/api/entries/0" }.not_to change(Entry, :count)

    expect(response).to have_http_status(:not_found)
    expect(response.parsed_body).to eq("error" => "明細が見つかりません")
  end

  it "削除済みの明細をもう一度削除すると 404 を返す" do
    2.times { delete "/api/entries/#{entry.id}" }

    expect(response).to have_http_status(:not_found)
  end
end
