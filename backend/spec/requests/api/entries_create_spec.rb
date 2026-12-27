require "rails_helper"

RSpec.describe "POST /api/entries", type: :request do
  let!(:food) { Category.create!(kind: "expense", name: "食費", position: 1) }
  let!(:salary) { Category.create!(kind: "income", name: "給与", position: 1) }

  def post_entry(attrs)
    post "/api/entries", params: { entry: attrs }, as: :json
  end

  let(:valid_attrs) do
    { occurred_on: "2026-12-28", kind: "expense", category_id: food.id, amount: 1200, memo: "  ランチ  " }
  end

  context "入力が正しいとき" do
    it "明細を登録し、201 と登録した明細を返す" do
      expect { post_entry(valid_attrs) }.to change(Entry, :count).by(1)

      expect(response).to have_http_status(:created)
      entry = Entry.last
      expect(response.parsed_body).to eq(
        "id" => entry.id, "occurred_on" => "2026-12-28", "kind" => "expense", "category_id" => food.id,
        "category_name" => "食費", "amount" => 1200, "memo" => "ランチ"
      )
    end

    it "メモが空白だけなら null で登録する" do
      post_entry(valid_attrs.merge(memo: "   "))

      expect(response).to have_http_status(:created)
      expect(Entry.last.memo).to be_nil
    end

    it "金額は文字列でも受け付ける" do
      post_entry(valid_attrs.merge(amount: "250000", kind: "income", category_id: salary.id))

      expect(response).to have_http_status(:created)
      expect(Entry.last.amount).to eq(250_000)
    end

    it "登録した明細は、その月の一覧に表示される" do
      post_entry(valid_attrs)
      get "/api/entries", params: { month: "2026-12" }

      expect(response.parsed_body.map { |e| e["memo"] }).to eq([ "ランチ" ])
    end
  end

  context "入力に誤りがあるとき" do
    it "422 と、フィールドごとのエラーメッセージを返し、登録しない" do
      attrs = { occurred_on: "2026-02-30", kind: "expense", category_id: salary.id, amount: "1.5", memo: "あ" * 101 }

      expect { post_entry(attrs) }.not_to change(Entry, :count)

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.parsed_body).to eq(
        "errors" => {
          "occurred_on" => [ "日付が正しくありません" ],
          "category_id" => [ "収支区分に合ったカテゴリを選択してください" ],
          "amount" => [ "金額は 1〜9,999,999 円の整数で入力してください" ],
          "memo" => [ "メモは 100 文字以内で入力してください" ]
        }
      )
    end

    it "必須項目が空なら、それぞれの「入力・選択してください」を返す" do
      post_entry(occurred_on: "", kind: "", category_id: "", amount: "")

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.parsed_body["errors"]).to eq(
        "occurred_on" => [ "日付を入力してください" ],
        "kind" => [ "収支区分を選択してください" ],
        "category_id" => [ "カテゴリを選択してください" ],
        "amount" => [ "金額を入力してください" ]
      )
    end

    it "存在しないカテゴリなら「カテゴリを選択してください」" do
      post_entry(valid_attrs.merge(category_id: 0))

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.parsed_body["errors"]).to eq("category_id" => [ "カテゴリを選択してください" ])
    end

    it "許可していない項目（id・created_at）は無視する" do
      post_entry(valid_attrs.merge(id: 999_999, created_at: "2000-01-01T00:00:00Z"))

      expect(response).to have_http_status(:created)
      expect(Entry.last.id).not_to eq(999_999)
      expect(Entry.last.created_at.year).to be >= 2026
    end
  end

  # JSON の最上位に明細の項目を置いた場合は、Rails が entry の下にまとめて扱う（wrap_parameters）。
  # 明細の項目が 1 つも無いときだけ、entry が無いものとして 400 になる。
  it "明細の項目が 1 つも無いときは 400 を返す" do
    post "/api/entries", params: { foo: "bar" }, as: :json

    expect(response).to have_http_status(:bad_request)
  end

  it "フロントエンド（http://localhost:5173）からの POST を許可する" do
    process :options, "/api/entries", headers: {
      "Origin" => "http://localhost:5173", "Access-Control-Request-Method" => "POST",
      "Access-Control-Request-Headers" => "Content-Type"
    }

    expect(response.headers["Access-Control-Allow-Origin"]).to eq("http://localhost:5173")
    expect(response.headers["Access-Control-Allow-Methods"]).to include("POST")
  end
end
