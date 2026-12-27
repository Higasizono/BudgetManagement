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
bin/rails db:prepare   # 開発用・テスト用のデータベースを作成する
```

接続先は `backend/config/database.yml` に書いてあり、初期値は Docker の MySQL（`127.0.0.1:3307`、ユーザー `root`、パスワード `password`）。環境変数 `DB_HOST` / `DB_PORT` / `DB_USERNAME` / `DB_PASSWORD` で変えられる。

### 起動と動作確認

```sh
bin/rails server   # http://localhost:3000 で起動する
```

| URL | 返す内容 |
|-----|---------|
| `GET /api/health` | DB に接続できれば 200 と `{"status":"ok","database":"ok"}`、できなければ 503 と `{"status":"error","database":"error"}` |
| `GET /up` | Rails 標準のヘルスチェック（DB には接続しない） |

フロントエンドの開発サーバー（`http://localhost:5173`）からのアクセスは CORS で許可している。

### テスト・静的解析

テストはテスト用のデータベースを使うため、先に MySQL を起動しておく。

```sh
bundle exec rspec     # テスト（RSpec）
bundle exec rubocop   # 静的解析（RuboCop）
```
