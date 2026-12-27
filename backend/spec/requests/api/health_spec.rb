require "rails_helper"

RSpec.describe "GET /api/health", type: :request do
  it "200 と status: ok を返す" do
    get "/api/health"

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to eq("status" => "ok")
  end

  it "フロントエンド（http://localhost:5173）からのアクセスを許可する" do
    get "/api/health", headers: { "Origin" => "http://localhost:5173" }

    expect(response.headers["Access-Control-Allow-Origin"]).to eq("http://localhost:5173")
  end
end
