# 家計簿アプリ

RaiseTech 初級編の最終課題として、要件定義から AWS（EC2 / RDS）への公開までを一人で行う家計簿アプリ。
収入・支出の明細を登録・編集・削除し、月ごとの合計を確認できるようにする。

## ドキュメント

要件定義から設計までのドキュメントは `docs/` 配下にある。

| ドキュメント | 説明 |
|-------------|------|
| [要件定義書](docs/requirements.md) | プロジェクト概要・主な機能・非機能要件・スコープ外事項 |
| [機能一覧](docs/features.md) | 機能ID（E-xx / C-xx / M-xx / T-xx / G-xx / B-xx / D-xx）と概要の一覧 |
| [機能要件](docs/functional-requirements.md) | ユースケース・操作フロー・バリデーションルール・API通信エラー時の挙動 |
| [画面要件](docs/screen-requirements.md) | 画面一覧・共通の表示形式・表示要件・インタラクション仕様 |
| [画面設計書](docs/screen-design.md) | コンポーネント構成・データの受け渡し・状態別レイアウト |
| [画面遷移図](docs/screen-flow.md) | 画面・ダイアログ間の遷移・UIフロー（Mermaid） |
| [ER図](docs/er-diagram.md) | データモデル・エンティティ定義・リレーション |
| [データベース設計](docs/database-design.md) | MySQL のテーブル定義・インデックス・DDL・主なクエリ |
| [技術スタック](docs/tech-stack.md) | 採用技術・バージョン・選定理由 |

## プロトタイプ

画面と操作の流れを確かめるための、HTML / CSS / JavaScript だけで動くプロトタイプを `prototype/` 配下に置いている。データはブラウザの localStorage に保存し、サーバーは使わない。

| ファイル | 説明 |
|---------|------|
| [index.html](prototype/index.html) | 画面の構造 |
| [style.css](prototype/style.css) | 見た目 |
| [script.js](prototype/script.js) | 動き（明細・予算の操作、集計、グラフ、入力チェック） |

### 開き方

1. リポジトリをクローンする
2. `prototype/index.html` をブラウザで開く（サーバーの起動は不要）
3. 画面下の「サンプルデータを入れる」で、直近 6 か月分のデータを入れて操作を試せる

## バックエンド

`backend/` 配下に Ruby on Rails（API モード）のアプリケーションを置いている。データベースは、リポジトリ直下の `compose.yaml` で起動する MySQL 8.4（Docker）を使う。

### 必要なもの

- [mise](https://mise.jdx.dev/)（Ruby のバージョン管理。`backend/mise.toml` に書いた Ruby 4.0 系に切り替える）
- mysql-client（`mysql2` gem のビルドに使う）
- [Docker Desktop](https://www.docker.com/products/docker-desktop/)（MySQL を動かす）

```sh
brew install mise mysql-client
echo 'eval "$(mise activate zsh)"' >> ~/.zshrc   # 追記後、ターミナルを開き直す
```

### データベースの起動

Docker Desktop を起動してから、リポジトリ直下で実行する。

```sh
docker compose up -d   # MySQL を起動する（127.0.0.1:3307）
docker compose ps      # STATUS が (healthy) になれば準備完了
```

3306 番ではなく 3307 番で公開しているのは、Mac に別の MySQL が入っていても競合しないようにするため。

止めるときは `docker compose stop`（データは残る）。`docker compose down -v` はコンテナと一緒にデータも消える。

### セットアップ

```sh
cd backend
mise trust && mise install
bundle config --local build.mysql2 "--with-mysql-config=$(brew --prefix mysql-client)/bin/mysql_config"
bundle install
bin/rails db:prepare   # データベースを作成し、テーブルとカテゴリ 13 件を用意する
bin/rails db:sample    # 開発用のサンプル明細（直近 6 か月分）を入れる
```

| コマンド | 内容 |
|---------|------|
| `bin/rails db:prepare` | データベースが無ければ作成し、マイグレーションを実行する。新しく作ったときは `db:seed` も実行する |
| `bin/rails db:seed` | 固定カテゴリ 13 件を入れる。何回実行しても増えない |
| `bin/rails db:sample` | 当月を含む直近 6 か月分のサンプル明細を入れる。**既存の明細はすべて消える**。開発環境でのみ実行できる |

接続先は `backend/config/database.yml` に書いてあり、初期値は Docker の MySQL（`127.0.0.1:3307`、ユーザー `root`、パスワード `password`）。環境変数 `DB_HOST` / `DB_PORT` / `DB_USERNAME` / `DB_PASSWORD` で変えられる。

### 起動と動作確認

```sh
bin/rails server   # http://localhost:3000 で起動する
```

| URL | 返す内容 |
|-----|---------|
| `GET /api/health` | DB に接続できれば 200 と `{"status":"ok","database":"ok"}`、できなければ 503 と `{"status":"error","database":"error"}` |
| `GET /up` | Rails 標準のヘルスチェック（DB には接続しない） |
| `GET /api/categories` | カテゴリ一覧（支出 → 収入の順、収支区分ごとの表示順） |
| `GET /api/entries?month=YYYY-MM` | 指定した月の明細一覧（日付の新しい順、同じ日付は登録の新しい順）。`month` が無い・不正（2000-01〜2099-12 の範囲外を含む）なときは 400 |
| `GET /api/summary?month=YYYY-MM` | 指定した月の収入合計・支出合計・収支と、カテゴリ別の支出合計（金額の大きい順。支出のないカテゴリは含まない）。`{"income": 250000, "expense": 1200, "balance": 248800, "expenses_by_category": [{"category_id": 1, "name": "食費", "amount": 1200}]}` の形で返す。明細が無い月は、合計はすべて 0、カテゴリ別は空の配列。`month` が無い・不正なときは 400 |
| `GET /api/monthly_trend?month=YYYY-MM` | 指定した月までの直近 6 か月の、月ごとの収入合計・支出合計・収支（古い順）。`[{"month": "2026-07", "income": 250000, "expense": 122270, "balance": 127730}, …]` の形で返す。明細が無い月も 0 で含める。`month` が無い・不正なときは 400 |
| `GET /api/budget?month=YYYY-MM` | 指定した月の支出予算。`{"amount": 200000}` の形で返し、未設定なら `null`。`month` が無い・不正なときは 400（`PUT`・`DELETE` も同じ） |
| `PUT /api/budget?month=YYYY-MM` | 指定した月の予算を保存する（設定済みなら上書き）。本文は `{"budget": {"amount": 200000}}`。成功時は 200 と保存した予算、入力に誤りがあるときは 422 |
| `DELETE /api/budget?month=YYYY-MM` | 指定した月の予算を削除し、204（本文なし）を返す。未設定の月でも 204 |
| `POST /api/entries` | 明細を 1 件登録する。本文は `{"entry": {"occurred_on", "kind", "category_id", "amount", "memo"}}`。成功時は 201 と登録した明細、入力に誤りがあるときは 422 と `{"errors": {"amount": ["金額は 1〜9,999,999 円の整数で入力してください"]}}` の形で欄ごとのエラーを返す |
| `PATCH /api/entries/:id` | 明細を 1 件更新する。本文と入力エラー（422）の形は `POST /api/entries` と同じ。成功時は 200 と更新後の明細、明細が無いときは 404 |
| `DELETE /api/entries/:id` | 明細を 1 件削除する。成功時は 204（本文なし）、明細が無いときは 404 |

```sh
curl -s http://localhost:3000/api/categories
curl -s "http://localhost:3000/api/entries?month=2026-12"
```

明細一覧の 1 件は次の形で返る。

```json
{
  "id": 132,
  "occurred_on": "2026-12-25",
  "kind": "income",
  "category_id": 10,
  "category_name": "給与",
  "amount": 250000,
  "memo": null
}
```

フロントエンドの開発サーバー（`http://localhost:5173`）からのアクセスは CORS で許可している。

### テスト・静的解析

テストはテスト用のデータベースを使うため、先に MySQL を起動しておく。

```sh
bundle exec rspec     # テスト（RSpec）
bundle exec rubocop   # 静的解析（RuboCop）
bin/brakeman          # セキュリティの静的解析（Brakeman）
bin/bundler-audit     # gem の既知の脆弱性の検査
bin/ci                # セットアップと、上記すべてをまとめて実行する
```

## フロントエンド

`frontend/` 配下に Vue 3 + TypeScript + Vite の画面を置いている。いまはトップページに、月の切り替えと、その月の収入・支出・収支の合計（バックエンドの `GET /api/summary`）、予算と残り金額（`/api/budget`）、明細一覧（`GET /api/entries`）、カテゴリ別支出の円グラフと表（`GET /api/summary`）、直近 6 か月の収支の棒グラフと表（`GET /api/monthly_trend`）を表示する。「＋ 明細を追加」から明細を登録でき（`POST /api/entries`）、各行の「編集」から内容を更新（`PATCH /api/entries/:id`）、「削除」から確認のうえ削除できる（`DELETE /api/entries/:id`）。

### 必要なもの

- Node.js（`frontend/package.json` の `engines` に書いた版。22.18 以上、または 24.12 以上）

### セットアップ

```sh
cd frontend
npm install
cp .env.example .env   # API の接続先（VITE_API_BASE_URL=http://localhost:3000）
```

### 起動

先に MySQL（`docker compose up -d`）とバックエンド（`bin/rails server`）を起動しておく。

```sh
npm run dev   # http://localhost:5173 で起動する
```

5173 番はバックエンドの CORS 設定と結びついているため、使用中のときは別のポートに逃げず、エラーで止まるようにしている。

### 静的解析・型チェック・ビルド

```sh
npm run lint         # oxlint → ESLint（直せるものは自動で直す）
npm run format       # Prettier で書式をそろえる
npm run check:lint   # oxlint → ESLint（検査だけ。CI で使う）
npm run check:format # Prettier（検査だけ。CI で使う）
npm run type-check   # vue-tsc
npm run build        # 型チェックとビルド（dist/ に出力）
npm audit            # npm パッケージの既知の脆弱性の検査
```

ビルドした画面は、`.env` の有無にかかわらず、画面と同じオリジンの `/api/` を呼ぶ（`frontend/.env.production` で設定している）。

## CI

PR を作成・更新したときと `main` に push したときに、GitHub Actions（`.github/workflows/ci.yml`）で次を自動実行する。

| ジョブ | 内容 |
|--------|------|
| フロントエンド | npm audit → Prettier → oxlint・ESLint → 型チェック・ビルド |
| バックエンド | RuboCop → Brakeman → bundler-audit → RSpec（MySQL 8.4 を使う） |
