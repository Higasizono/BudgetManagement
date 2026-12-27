---
name: run
description: Launch this budget app locally for manual verification — the MySQL container (Docker, port 3307), the Rails API backend (port 3000) and, once it exists, the Vite frontend (port 5173) — on their fixed ports. Use whenever asked to start, run, or check that the app works end-to-end.
---

# アプリの起動

## 固定ポート方針（最重要）

このアプリは、ポート番号が設定ファイル同士で結びついている。

| 対象 | ポート | 結びついている設定 |
|------|--------|--------------------|
| データベース（MySQL 8.4、Docker） | **3307**（`127.0.0.1` のみ） | `compose.yaml` の `ports`、`backend/config/database.yml` の `DB_PORT` の初期値 |
| バックエンド（Rails / Puma） | **3000** | `backend/config/boot.rb`（環境変数 `PORT` を 3000 に上書き）・`backend/config/puma.rb`、フロントエンドの `VITE_API_BASE_URL` |
| フロントエンド（Vite） | **5173** | `backend/config/initializers/cors.rb`（`http://localhost:5173` のみ許可） |

**ポートが競合しても、別のポートで起動してはいけない。** 別のポートで動かすと、Rails → MySQL の接続先や、フロントエンド → バックエンドの通信（API のベース URL・CORS の許可オリジン）が食い違い、正しく動かない。

### 3000 / 5173 が競合したとき

1. 使っているプロセスを停止する
   ```bash
   lsof -ti:3000 | xargs -r kill    # バックエンド用ポートを空ける
   lsof -ti:5173 | xargs -r kill    # フロントエンド用ポートを空ける
   ```
   これで止まらない場合のみ `kill -9` を使う:
   ```bash
   lsof -ti:3000 | xargs -r kill -9
   lsof -ti:5173 | xargs -r kill -9
   ```
2. ポートが空いたことを確認する（出力が空なら OK）
   ```bash
   lsof -i:3000 -i:5173
   ```
3. 空いたうえで、指定のポート（3000 / 5173）で起動し直す。

### 3307 が競合したとき

3307 番は**停止しない**。まず何が使っているかを確認する。

```bash
lsof -i:3307
docker compose ps
```

- このプロジェクトの MySQL コンテナ（`budgetmanagement-db-1`）が使っている場合は、すでに起動しているのでそのまま使う。コンテナが使っているとき、`lsof` の COMMAND にはコンテナ名ではなく Docker Desktop のプロセス（`com.docker...`）が表示されるので、`docker compose ps` の PORTS に `127.0.0.1:3307->3306/tcp` があるかで判断する。
- 別のプロセスが使っている場合は、勝手に停止せず、何が使っているかをユーザーに報告して指示を仰ぐ。

3306 番は Mac に入っている Homebrew の MySQL が使っている。このアプリのデータベースとは別物なので、停止・変更してはいけない。Rails の接続先も 3306 番に向けない。

## 起動手順

コマンドはリポジトリ直下から実行する。Ruby は mise で切り替えるため、`backend/` のコマンドは `mise exec --` を付けて実行する（mise が有効なシェルなら不要）。

1. Docker Desktop が起動しているか確認する。起動していなければ起動して、使えるようになるまで待つ
   ```bash
   docker info > /dev/null 2>&1 || open -a Docker
   ```
2. MySQL を起動し、`(healthy)` になるまで待つ
   ```bash
   docker compose up -d
   docker compose ps    # STATUS が (healthy) になれば OK
   ```
3. データベースを用意する（初回と、マイグレーションを追加したとき）
   ```bash
   cd backend && mise exec -- bin/rails db:prepare
   ```
4. バックエンドを起動する（3000 番、バックグラウンドで実行する）
   ```bash
   cd backend && mise exec -- bin/rails server
   ```
5. フロントエンドを起動する（5173 番、バックグラウンドで実行する。`.env` が無ければ `.env.example` をコピーする。依存パッケージが無ければ `npm install`）
   ```bash
   cd frontend && ([ -f .env ] || cp .env.example .env) && npm run dev
   ```
6. 動作確認
   ```bash
   curl -s -w " %{http_code}\n" http://localhost:3000/api/health
   # → {"status":"ok","database":"ok"} 200（DB に接続できないと 503）
   curl -s -o /dev/null -w "%{http_code}\n" http://localhost:5173/   # 200 なら OK
   ```
7. ブラウザで画面を開く（動作確認は必ずここまで行う）
   ```bash
   open http://localhost:5173
   ```
   当月の明細一覧が表示されれば OK。ユーザーが画面で確認できるよう、サーバーは動かしたままにする。

## 終わったら

- サーバーは、ユーザーが確認を終えて「止めてよい」と言ってから止める。
- 自分が起動した Rails / Vite のサーバーだけを、タスク ID やプロセス ID を指定して止める。
- MySQL のコンテナは止めなくてよい。止める場合は `docker compose stop`（データは残る）を使う。
- `docker compose down -v` はデータベースのデータを消すため、ユーザーの指示なしに実行してはいけない。

## テスト・静的解析

テストはテスト用のデータベース（`budgetmanagement_test`）を使うため、先に上の手順 2 で MySQL を起動しておく。

```bash
cd backend && mise exec -- bundle exec rspec
cd backend && mise exec -- bundle exec rubocop
cd frontend && npm run lint && npm run type-check && npm run build
```
