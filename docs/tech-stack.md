# 技術スタック

| 項目 | 内容 |
|------|------|
| 文書バージョン | 1.6 |
| 作成日 | 2026-12-28 |
| 更新日 | 2026-12-29 |
| 作成者 | Higasizono |

> **注記（v1.1での変更点）**: フロントエンドの雛形を作成したため、TypeScript の版を 6.0 系に確定させた（5 章）。create-vue の雛形に含まれる oxlint を静的解析に追加した。

> **注記（v1.2での変更点）**: CI（`.github/workflows/ci.yml`）を作成したため、6 章のジョブの内容を実際の構成に合わせた。フロントエンドに Prettier を追加し、バックエンドの静的解析に Brakeman・bundler-audit を明記した。

> **注記（v1.3での変更点）**: 未導入の技術（Chart.js・集計処理の Service・AWS）を明記した。

> **注記（v1.4での変更点）**: 集計処理の Service を作成したため、テストの説明を直した。

> **注記（v1.5での変更点）**: Chart.js・vue-chartjs を導入したため、未導入の注記を外した。

> **注記（v1.6での変更点）**: CI のフロントエンドのジョブに npm audit を追加した。

本書のバージョンは 2026-12-28 時点の最新の安定版をもとに、メジャー・マイナーまでを定める。パッチまでの確定値は、雛形を作成したときに `Gemfile.lock`（バックエンド）・`package-lock.json`（フロントエンド）で実際に入った版に更新する。

---

## 1. 全体構成

```
ブラウザ（PC）
  │  画面: Vue 3 + TypeScript（Vite でビルドした静的ファイル）
  │  API: JSON（Fetch API）
  ▼
Nginx ── 静的ファイルを返す
  │  /api/ を転送
  ▼
Puma + Ruby on Rails（API モード）
  │  ActiveRecord（mysql2）
  ▼
MySQL 8.4
```

| 環境 | 画面 | API | データベース |
|------|------|-----|--------------|
| ローカル | Vite の開発サーバー（5173 番） | Rails の開発サーバー（3000 番） | Docker Compose の MySQL |
| AWS（未作成） | EC2 の Nginx（80 番） | EC2 の Puma（外には非公開） | RDS for MySQL |

---

## 2. バックエンド

| レイヤー | 採用技術 | バージョン | 選定理由 |
|----------|----------|-----------|----------|
| 言語 | Ruby | 4.0 系 | 2025 年 12 月のリリースから 1 年分の修正が入った安定版。2026-12-25 リリースの 4.1 は、gem の対応がそろっていない可能性があるため見送る |
| フレームワーク | Ruby on Rails（API モード） | 8.1 系 | 最新の安定版（8.2 は開発中）。CRUD を少ないコードで書け、マイグレーション・バリデーション・テストの仕組みがそろっている。画面は Vue で作るため、ビューを持たない API モードにする |
| アプリケーションサーバー | Puma | 8 系 | Rails の標準のアプリケーションサーバー |
| DB ドライバ | mysql2 | 0.5 系 | Rails から MySQL に接続する標準のドライバ |
| バリデーション | Active Model Validations（Rails 標準） | — | [機能要件](functional-requirements.md) 2-1 のサーバー側の入力チェックを、モデルに宣言的に書ける |
| DB マイグレーション | Rails のマイグレーション | — | テーブルの変更をコードで履歴管理する（[データベース設計](database-design.md) 7 章） |
| CORS | rack-cors | 3.0 系 | ローカルでフロントエンド（5173 番）から API（3000 番）を呼べるようにする |
| JSON の返却 | `render json:`（Rails 標準） | — | テーブルが 3 つで返す形も単純なため、シリアライザの gem は入れない |
| テスト | RSpec（rspec-rails） | 8.1 系 | API（request spec）と集計処理（service spec）をテストする（[要件定義書](requirements.md) 3-5）。このほか、モデルのバリデーションを model spec でテストする |
| 静的解析 | RuboCop + rubocop-rails-omakase | 1.93 系 / 1.1 系 | Rails の新規作成時に標準で入る設定。規約を一から決めずに済む |
| セキュリティ検査 | Brakeman、bundler-audit | 8.1 系 / 0.9 系 | Rails の新規作成時に標準で入る。Brakeman はコードの脆弱性を、bundler-audit は gem の既知の脆弱性を検査する |

---

## 3. データベース

| レイヤー | 採用技術 | バージョン | 選定理由 |
|----------|----------|-----------|----------|
| DBMS | MySQL | 8.4（LTS） | 長期サポート版で、RDS でも使える。CHECK 制約が効く（[データベース設計](database-design.md) 4 章） |
| ローカル実行環境 | Docker Compose（イメージ `mysql:8.4`） | — | ローカルの MySQL を、誰がいつ起動しても同じ状態で用意できる |

---

## 4. フロントエンド

| レイヤー | 採用技術 | バージョン | 選定理由 |
|----------|----------|-----------|----------|
| UI フレームワーク | Vue | 3.5 系 | コンポーネント単位で画面を組み立てられる。最新の安定版 |
| 雛形作成 | create-vue（`npm create vue@latest`） | — | Vue 公式の雛形。TypeScript・Vue Router・ESLint を選んで作成できる |
| ビルドツール | Vite + @vitejs/plugin-vue | 8 系 / 6 系 | 開発サーバーの起動と画面の反映が速い。create-vue の標準 |
| 言語 | TypeScript + vue-tsc | 6.0 系 / 3.4 系 | 型で API のデータの形を明示する。`strict` を有効にする（[要件定義書](requirements.md) 3-5） |
| ルーティング | Vue Router | 5 系 | ページは 1 つだが、[画面設計書](screen-design.md) の構成（`App.vue` の `<RouterView>`）に合わせる。画面を増やすときにそのまま使える |
| スタイリング | Tailwind CSS（`@tailwindcss/vite`） | 4 系 | クラス名だけでスタイルを書け、CSS ファイルの設計がいらない |
| グラフ | Chart.js + vue-chartjs | 4.6 系 / 5.3 系 | 円グラフと棒グラフの両方を描け、資料が多い。ライブラリの利用は `CategoryPieChart`・`MonthlyBarChart` の 2 つに閉じ込める（[画面設計書](screen-design.md) 1-2） |
| HTTP クライアント | Fetch API（ブラウザ標準） | — | CRUD と集計の取得だけなので、追加のライブラリはいらない |
| 静的解析 | ESLint + eslint-plugin-vue + typescript-eslint、oxlint | 10 系 / 10 系、1.97 系 | Vue のテンプレートと TypeScript の両方を検査できる（[要件定義書](requirements.md) 3-5）。oxlint は create-vue の雛形に含まれる高速なリンターで、ESLint の前に実行する（`npm run lint`） |
| フォーマッター | Prettier | 3.10 系 | 書式を自動でそろえる。ESLint の書式の規則は無効にし、役割が重ならないようにする |

フロントエンドの自動テスト（Vitest など）は今回入れない。テストはバックエンドの RSpec で行う（[要件定義書](requirements.md) 3-5）。

---

## 5. 雛形作成時に確定させる事項

| 項目 | 現状 | 確定のしかた |
|------|------|--------------|
| TypeScript の版 | **確定: 6.0 系**。最新は 7.1（Go で作り直された版）だが、create-vue（3.20261210）が雛形に入れる版は `~6.0.0` だった。この版で `vue-tsc --build` による型チェックとビルドが通ることを確かめた | 確定済み。7 系への更新は、create-vue が 7 系を入れるようになってから検討する |
| EC2 への Ruby の導入方法 | Amazon Linux 2023 の標準パッケージに Ruby 4.0 が無い可能性がある。t3.micro 上でソースからビルドすると、時間がかかりメモリも足りない | インフラ設計書（作成予定）で、Mac でビルドして送る方法と Docker を使う方法などを比べて決める |

---

## 6. CI

| レイヤー | 採用技術 | 選定理由 |
|----------|----------|----------|
| CI | GitHub Actions（`.github/workflows/ci.yml`） | PR 時と main への push 時に、次を自動実行する（[要件定義書](requirements.md) 3-5） |

| ジョブ | 実行内容 |
|--------|----------|
| フロントエンド | npm audit → Prettier → oxlint・ESLint → 型チェック（vue-tsc）・ビルド |
| バックエンド | RuboCop → Brakeman → bundler-audit → RSpec。RSpec はデータベースを使うため、MySQL 8.4 をサービスコンテナで起動する |
| インフラ（未作成。`infra/` を作るときに追加する） | `terraform fmt` → `terraform validate` → TFLint、デプロイスクリプトの ShellCheck。AWS には接続しない |

---

## 7. インフラ

構成の詳細はインフラ設計書（作成予定）で定める。`infra/` は未作成で、この章の技術はまだ導入していない。

| レイヤー | 採用技術 | 選定理由 |
|----------|----------|----------|
| クラウド | AWS（東京リージョン `ap-northeast-1`） | 課題の指定。EC2・RDS などの代表的なサービスを学べる |
| サーバー | Amazon EC2（t3.micro / Amazon Linux 2023） | 画面と API を 1 台にまとめ、構成を最小限にする |
| データベース | Amazon RDS for MySQL（db.t4g.micro / シングル AZ） | ローカルと同じ MySQL 8.4 系。OS やパッチの管理を AWS に任せられる |
| Web サーバー | Nginx | Vue のビルド結果を返し、`/api/` を Puma に転送する。Puma を外に開けずに済む |
| IaC | Terraform + hashicorp/aws provider | マネジメントコンソールを手で操作せず、コードで作成・削除できる（[要件定義書](requirements.md) 3-7） |
| AWS 操作 | AWS CLI | 認証と、状態の確認に使う |
| デプロイ | シェルスクリプト（`infra/deploy/deploy.sh`）+ scp / ssh + systemd | 1 台構成のため、CI/CD やコンテナの仕組みを入れない方が単純。1 本のスクリプトでデプロイする（[要件定義書](requirements.md) 3-7） |
| Lint | TFLint / ShellCheck | Terraform とシェルスクリプトの誤りを、AWS に接続せずに見つける |
