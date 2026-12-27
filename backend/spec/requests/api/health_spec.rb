require "rails_helper"

RSpec.describe "GET /api/health", type: :request do
  context "DB に接続できるとき" do
    it "200 と status: ok、database: ok を返す" do
      get "/api/health"

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body).to eq("status" => "ok", "database" => "ok")
    end
  end

  context "DB に接続できないとき" do
    before do
      allow(ActiveRecord::Base).to receive(:with_connection)
        .and_raise(ActiveRecord::ConnectionNotEstablished)
    end

    it "503 と status: error、database: error を返す" do
      get "/api/health"

      expect(response).to have_http_status(:service_unavailable)
      expect(response.parsed_body).to eq("status" => "error", "database" => "error")
    end
  end

  it "フロントエンド（http://localhost:5173）からのアクセスを許可する" do
    get "/api/health", headers: { "Origin" => "http://localhost:5173" }

    expect(response.headers["Access-Control-Allow-Origin"]).to eq("http://localhost:5173")
  end
end
