require "rails_helper"

RSpec.describe "/api/budget", type: :request do
  let(:december) { Date.new(2026, 12, 1) }

  def put_budget(amount, month: "2026-12")
    put "/api/budget?month=#{month}", params: { budget: { amount: amount } }, as: :json
  end

  describe "GET" do
    it "指定した月の予算を返す" do
      Budget.create!(target_month: december, amount: 200_000)
      Budget.create!(target_month: december.next_month, amount: 100_000)

      get "/api/budget", params: { month: "2026-12" }

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body).to eq("amount" => 200_000)
    end

    it "未設定の月は amount が null" do
      get "/api/budget", params: { month: "2026-12" }

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body).to eq("amount" => nil)
    end
  end

  describe "PUT" do
    it "未設定の月なら登録する" do
      expect { put_budget(200_000) }.to change(Budget, :count).by(1)

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body).to eq("amount" => 200_000)
      expect(Budget.last.target_month).to eq(december)
    end

    it "設定済みの月なら上書きし、ほかの月は変えない" do
      Budget.create!(target_month: december, amount: 200_000)
      other = Budget.create!(target_month: december.next_month, amount: 100_000)

      expect { put_budget(150_000) }.not_to change(Budget, :count)

      expect(response).to have_http_status(:ok)
      expect(Budget.find_by(target_month: december).amount).to eq(150_000)
      expect(other.reload.amount).to eq(100_000)
    end

    it "金額に誤りがあれば 422 とエラーメッセージを返し、保存しない" do
      Budget.create!(target_month: december, amount: 200_000)

      [ "", 0, 10_000_000, "1.5" ].each do |amount|
        put_budget(amount)

        expect(response).to have_http_status(:unprocessable_content)
        expect(response.parsed_body).to eq("errors" => { "amount" => [ "予算は 1〜9,999,999 円の整数で入力してください" ] })
      end
      expect(Budget.find_by(target_month: december).amount).to eq(200_000)
    end
  end

  describe "DELETE" do
    it "指定した月の予算だけを削除し、204 を返す" do
      Budget.create!(target_month: december, amount: 200_000)
      other = Budget.create!(target_month: december.next_month, amount: 100_000)

      delete "/api/budget?month=2026-12"

      expect(response).to have_http_status(:no_content)
      expect(Budget.all).to eq([ other ])
    end

    it "未設定の月でも 204 を返す" do
      delete "/api/budget?month=2026-12"

      expect(response).to have_http_status(:no_content)
    end
  end

  it "month が無い・不正なときは、どの操作も 400 を返す" do
    [ "", "?month=2026-13", "?month=2100-01" ].each do |query|
      get "/api/budget#{query}"
      expect(response).to have_http_status(:bad_request)
      put "/api/budget#{query}", params: { budget: { amount: 1 } }, as: :json
      expect(response).to have_http_status(:bad_request)
      delete "/api/budget#{query}"
      expect(response).to have_http_status(:bad_request)
    end
    expect(Budget.count).to eq(0)
  end
end
