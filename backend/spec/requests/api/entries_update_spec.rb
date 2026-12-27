require "rails_helper"

RSpec.describe "PATCH /api/entries/:id", type: :request do
  let!(:food) { Category.create!(kind: "expense", name: "食費", position: 1) }
  let!(:salary) { Category.create!(kind: "income", name: "給与", position: 1) }
  let!(:entry) { Entry.create!(occurred_on: "2026-12-28", kind: "expense", category: food, amount: 1200, memo: "ランチ") }

  def patch_entry(attrs, id: entry.id)
    patch "/api/entries/#{id}", params: { entry: attrs }, as: :json
  end

  it "全項目を更新し、200 と更新後の明細を返す" do
    attrs = { occurred_on: "2026-11-25", kind: "income", category_id: salary.id, amount: 250_000, memo: "  11月分  " }

    expect { patch_entry(attrs) }.not_to change(Entry, :count)

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to eq(
      "id" => entry.id, "occurred_on" => "2026-11-25", "kind" => "income", "category_id" => salary.id,
      "category_name" => "給与", "amount" => 250_000, "memo" => "11月分"
    )
    expect(entry.reload).to have_attributes(
      occurred_on: Date.new(2026, 11, 25), kind: "income", category: salary, amount: 250_000, memo: "11月分"
    )
  end

  it "送った項目だけを更新する" do
    patch_entry({ amount: 1500 })

    expect(response).to have_http_status(:ok)
    expect(entry.reload).to have_attributes(amount: 1500, memo: "ランチ", category: food)
  end

  it "メモを空にすると null になる" do
    patch_entry({ memo: "" })

    expect(response).to have_http_status(:ok)
    expect(entry.reload.memo).to be_nil
  end

  it "入力に誤りがあれば、422 と欄ごとのエラーを返し、更新しない" do
    patch_entry({ occurred_on: "2026-02-30", category_id: salary.id, amount: "1.5", memo: "あ" * 101 })

    expect(response).to have_http_status(:unprocessable_content)
    expect(response.parsed_body).to eq(
      "errors" => {
        "occurred_on" => [ "日付が正しくありません" ],
        "category_id" => [ "収支区分に合ったカテゴリを選択してください" ],
        "amount" => [ "金額は 1〜9,999,999 円の整数で入力してください" ],
        "memo" => [ "メモは 100 文字以内で入力してください" ]
      }
    )
    expect(entry.reload).to have_attributes(occurred_on: Date.new(2026, 12, 28), category: food, amount: 1200, memo: "ランチ")
  end

  it "明細が無ければ 404 を返す" do
    patch_entry({ amount: 1500 }, id: 0)

    expect(response).to have_http_status(:not_found)
    expect(response.parsed_body).to eq("error" => "明細が見つかりません")
  end

  it "許可していない項目（id・created_at）は無視する" do
    expect { patch_entry({ amount: 1500, id: 999_999, created_at: "2000-01-01T00:00:00Z" }) }
      .not_to(change { entry.reload.created_at })

    expect(response).to have_http_status(:ok)
    expect(entry.reload.amount).to eq(1500)
  end
end
