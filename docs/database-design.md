# データベース設計

| 項目 | 内容 |
|------|------|
| 文書バージョン | 1.9 |
| 作成日 | 2026-12-28 |
| 更新日 | 2026-12-29 |
| 作成者 | Higasizono |

> **注記（v1.1での変更点）**: ローカルの MySQL を Docker Compose で用意したため、1 章に「接続先」を追加した。ローカルは 127.0.0.1:3307 に接続する。

> **注記（v1.2での変更点）**: 開発用のサンプル明細を投入するタスク `bin/rails db:sample` を作成したため、6 章に「開発用のサンプルデータ」を追加した。

> **注記（v1.3での変更点）**: 実装に合わせて、明細一覧のクエリとテスト用データベースの説明を直した。`budgets` テーブルと集計のクエリが未実装であることを明記した。

> **注記（v1.4での変更点）**: 月次集計を実装したため、未実装の注記を外した。

> **注記（v1.5での変更点）**: `budgets` テーブルを作成したため、未作成の注記を外した。

> **注記（v1.6での変更点）**: カテゴリ別の支出集計と円グラフを実装したため、未実装の注記を外した。

> **注記（v1.7での変更点）**: 直近 6 か月の収支の棒グラフと表を実装したため、未実装の注記を外した。

> **注記（v1.8での変更点）**: 本番で `DATABASE_URL` が未設定のときは、起動を止めることを追記した。

> **注記（v1.9での変更点）**: 5-4 の SQL を、実装に合わせて並べ替えのない形にした。

本書は [ER図](er-diagram.md) で定めたテーブルを、MySQL 上でどう作るかを定める。各カラムの意味は ER 図を正とする。テーブルは Rails のマイグレーション（`backend/db/migrate/`）で作成し、本書の DDL はマイグレーションで作られる状態を示す。

---

## 1. データベース全体の設定

| 項目 | 内容 |
|------|------|
| データベース | MySQL 8.4（ローカルは Docker Compose、AWS は RDS for MySQL） |
| ストレージエンジン | InnoDB |
| 文字コード | `utf8mb4`（照合順序 `utf8mb4_0900_ai_ci`）。メモに絵文字が入っても保存できる |
| タイムゾーン | データベースには UTC で保存する（Rails の既定）。Rails 側は `config.time_zone = "Tokyo"` とし、画面には日本時間で表示する |
| 日付の扱い | 明細の日付・予算の対象年月は DATE 型で、タイムゾーンの変換をしない。「当月」「今日」はブラウザの日付で決める |

### データベース名

| 環境 | データベース名 | 用途 |
|------|----------------|------|
| 開発（ローカル） | `budgetmanagement_development` | 開発サーバーで使う |
| テスト（ローカル・CI） | `budgetmanagement_test` | RSpec で使う。テストごとにトランザクションをロールバックし、データを残さない |
| 本番（AWS RDS） | `budgetmanagement` | AWS 上のアプリで使う |

### 接続先

| 環境 | 接続先 | 接続情報の渡し方 |
|------|--------|------------------|
| 開発・テスト（ローカル） | Docker Compose の MySQL（`127.0.0.1:3307`）。Mac に別の MySQL が入っていても競合しないよう、3306 番ではなく 3307 番で公開する | `backend/config/database.yml` の初期値（ローカル専用のパスワード）。環境変数 `DB_HOST` / `DB_PORT` / `DB_USERNAME` / `DB_PASSWORD` で変えられる |
| 本番（AWS RDS） | RDS for MySQL | 環境変数 `DATABASE_URL` で渡し、Git に入れない。未設定なら起動を止める |

---

## 2. テーブル定義

### 2-1. categories（カテゴリ）

| カラム名 | 型 | NULL | 制約 |
|----------|----|------|------|
| id | BIGINT | 不可 | 主キー、AUTO_INCREMENT |
| kind | VARCHAR(10) | 不可 | CHECK: `income` / `expense` のいずれか |
| name | VARCHAR(20) | 不可 | 一意: (`kind`, `name`) |
| position | INT | 不可 | 一意: (`kind`, `position`)。CHECK: 1 以上 |
| created_at | DATETIME(6) | 不可 | — |
| updated_at | DATETIME(6) | 不可 | — |

### 2-2. entries（明細）

| カラム名 | 型 | NULL | 制約 |
|----------|----|------|------|
| id | BIGINT | 不可 | 主キー、AUTO_INCREMENT |
| occurred_on | DATE | 不可 | CHECK: 2000-01-01〜2099-12-31 |
| kind | VARCHAR(10) | 不可 | CHECK: `income` / `expense` のいずれか |
| category_id | BIGINT | 不可 | 外部キー → `categories.id`（ON DELETE RESTRICT） |
| amount | INT | 不可 | CHECK: 1〜9,999,999 |
| memo | VARCHAR(100) | 可 | — |
| created_at | DATETIME(6) | 不可 | — |
| updated_at | DATETIME(6) | 不可 | — |

- `kind` と `categories.kind` の一致は、テーブルをまたぐためデータベースの制約では検査せず、Rails のモデルのバリデーションで検査する
- `memo` の 100 文字は、`utf8mb4` の VARCHAR が文字数で数えるため、日本語でも 100 文字まで入る

### 2-3. budgets（予算）

| カラム名 | 型 | NULL | 制約 |
|----------|----|------|------|
| id | BIGINT | 不可 | 主キー、AUTO_INCREMENT |
| target_month | DATE | 不可 | 一意。CHECK: 月の 1 日であること、2000-01-01〜2099-12-01 |
| amount | INT | 不可 | CHECK: 1〜9,999,999 |
| created_at | DATETIME(6) | 不可 | — |
| updated_at | DATETIME(6) | 不可 | — |

### 2-4. 制約の役割分担

入力チェックは、Rails のモデルのバリデーションを主とし、データベースの制約は最後の守りとする。

| チェック内容 | Rails のバリデーション | データベースの制約 |
|--------------|------------------------|--------------------|
| 必須項目 | ○（エラーメッセージを返す） | ○ NOT NULL |
| 金額・日付の範囲、収支区分の値 | ○ | ○ CHECK |
| メモの文字数 | ○ | ○ VARCHAR(100) |
| 収支区分とカテゴリの一致 | ○ | —（テーブルをまたぐため） |
| 予算が月に 1 件 | ○ | ○ 一意インデックス |
| 存在するカテゴリ | ○ | ○ 外部キー |

Rails のバリデーションを通らない書き込み（コンソールでの直接の更新など）があっても、データベースの制約で不正な値を防げる。

---

## 3. インデックス

| テーブル | インデックス名 | カラム | 種類 | 使う場面 |
|----------|----------------|--------|------|----------|
| categories | `index_categories_on_kind_and_name` | kind, name | 一意 | 同じ収支区分のカテゴリ名の重複を防ぐ |
| categories | `index_categories_on_kind_and_position` | kind, position | 一意 | 収支区分ごとの表示順での取得 |
| entries | `index_entries_on_occurred_on_and_created_at` | occurred_on, created_at | 通常 | 表示月の明細一覧（日付の範囲で絞り、日付・登録順で並べる）、月ごとの集計 |
| entries | `index_entries_on_category_id` | category_id | 通常 | 外部キー。カテゴリ別集計 |
| budgets | `index_budgets_on_target_month` | target_month | 一意 | 表示月の予算の取得、月 1 件の保証 |

明細の絞り込みは「表示月の 1 日〜末日」の範囲で行う。`MONTH(occurred_on) = 12` のように関数をかけるとインデックスが使えないため、使わない。

---

## 4. DDL（MySQL）

```sql
-- カテゴリ
CREATE TABLE categories (
    id          BIGINT       NOT NULL AUTO_INCREMENT,
    kind        VARCHAR(10)  NOT NULL,
    name        VARCHAR(20)  NOT NULL,
    position    INT          NOT NULL,
    created_at  DATETIME(6)  NOT NULL,
    updated_at  DATETIME(6)  NOT NULL,
    PRIMARY KEY (id),
    UNIQUE KEY index_categories_on_kind_and_name     (kind, name),
    UNIQUE KEY index_categories_on_kind_and_position (kind, position),
    CONSTRAINT chk_categories_kind     CHECK (kind IN ('income', 'expense')),
    CONSTRAINT chk_categories_position CHECK (position >= 1)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- 明細
CREATE TABLE entries (
    id           BIGINT        NOT NULL AUTO_INCREMENT,
    occurred_on  DATE          NOT NULL,
    kind         VARCHAR(10)   NOT NULL,
    category_id  BIGINT        NOT NULL,
    amount       INT           NOT NULL,
    memo         VARCHAR(100)  NULL,
    created_at   DATETIME(6)   NOT NULL,
    updated_at   DATETIME(6)   NOT NULL,
    PRIMARY KEY (id),
    KEY index_entries_on_occurred_on_and_created_at (occurred_on, created_at),
    KEY index_entries_on_category_id                (category_id),
    CONSTRAINT fk_entries_category_id
        FOREIGN KEY (category_id) REFERENCES categories (id) ON DELETE RESTRICT,
    CONSTRAINT chk_entries_kind        CHECK (kind IN ('income', 'expense')),
    CONSTRAINT chk_entries_amount      CHECK (amount BETWEEN 1 AND 9999999),
    CONSTRAINT chk_entries_occurred_on CHECK (occurred_on BETWEEN '2000-01-01' AND '2099-12-31')
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- 予算
CREATE TABLE budgets (
    id            BIGINT       NOT NULL AUTO_INCREMENT,
    target_month  DATE         NOT NULL,
    amount        INT          NOT NULL,
    created_at    DATETIME(6)  NOT NULL,
    updated_at    DATETIME(6)  NOT NULL,
    PRIMARY KEY (id),
    UNIQUE KEY index_budgets_on_target_month (target_month),
    CONSTRAINT chk_budgets_target_month_first_day CHECK (DAY(target_month) = 1),
    CONSTRAINT chk_budgets_target_month_range     CHECK (target_month BETWEEN '2000-01-01' AND '2099-12-01'),
    CONSTRAINT chk_budgets_amount                 CHECK (amount BETWEEN 1 AND 9999999)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
```

- `created_at`・`updated_at` は Rails が値を入れるため、データベースの DEFAULT は付けない
- CHECK 制約はマイグレーションで `add_check_constraint` を使って作る

---

## 5. 主なクエリ

画面の表示に使う主なクエリ。例は表示月が 2026年12月の場合。実装では ActiveRecord のクエリメソッドで組み立て、値はプレースホルダで渡す（[要件定義書](requirements.md) 3-3）。

### 5-1. 表示月の明細一覧（E-01）

```sql
SELECT entries.*
FROM entries
WHERE occurred_on BETWEEN '2026-12-01' AND '2026-12-31'
ORDER BY occurred_on DESC, created_at DESC, id DESC;

-- 上の明細で使われているカテゴリ
SELECT categories.* FROM categories WHERE id IN (1, 4, 10);
```

カテゴリ名は `includes(:category)` でまとめて取得する（明細 1 件ごとにクエリを発行しない）。登録日時まで同じ明細の順序が変わらないよう、最後に `id` で並べる。

### 5-2. 月次集計（M-01〜M-03）

```sql
SELECT kind, SUM(amount) AS total
FROM entries
WHERE occurred_on BETWEEN '2026-12-01' AND '2026-12-31'
GROUP BY kind;
```

収入・支出のどちらかの明細がない場合は行が返らないため、アプリ側で 0 円として扱う。収支はアプリ側で「収入合計 − 支出合計」を計算する。

### 5-3. カテゴリ別支出合計（T-01）

```sql
SELECT c.id, c.name, SUM(e.amount) AS total
FROM entries e
JOIN categories c ON c.id = e.category_id
WHERE e.kind = 'expense'
  AND e.occurred_on BETWEEN '2026-12-01' AND '2026-12-31'
GROUP BY c.id, c.name
ORDER BY total DESC, c.id;
```

割合（支出合計に占める %）はアプリ側で計算する。

### 5-4. 直近 6 か月の収支（G-02）

```sql
SELECT DATE_FORMAT(occurred_on, '%Y-%m') AS month, kind, SUM(amount) AS total
FROM entries
WHERE occurred_on BETWEEN '2026-07-01' AND '2026-12-31'
GROUP BY month, kind;
```

明細がない月は行が返らないため、アプリ側で 6 か月分の枠を古い順に作って 0 円で埋める。並び順もこの枠で決まるため、SQL では並べ替えない。

### 5-5. 表示月の予算（B-01〜B-03）

```sql
SELECT budgets.*
FROM budgets
WHERE target_month = '2026-12-01'
LIMIT 1;
```

予算の保存は、同じ `target_month` の行があれば金額を更新し、なければ追加する（[機能要件](functional-requirements.md) 2-1「同じ年月に保存すると上書きする」）。

---

## 6. 初期データ

`backend/db/seeds.rb` で、[ER図](er-diagram.md) 2 章「初期データ」の固定カテゴリ 13 件を投入する。

- `bin/rails db:seed` を何回実行しても同じ状態になるよう、(`kind`, `name`) で探して、なければ作る（`find_or_create_by!`）
- 本番（RDS）でも、デプロイ時に同じ seeds を実行して投入する
- 明細・予算の初期データは入れない

### 開発用のサンプルデータ

画面や API の動作確認のため、開発環境にだけサンプル明細を入れるタスク `bin/rails db:sample` を用意する（`backend/lib/tasks/sample.rake`、中身は `backend/lib/sample_entries.rb`）。

- 当月を含む直近 6 か月分の明細（月 11〜13 件、計 72 件）を入れる。内容はプロトタイプのサンプルデータと同じで、乱数は使わない
- 実行すると既存の明細をすべて消してから入れ直すため、何回実行しても件数は増えない
- 開発環境（`RAILS_ENV=development`）以外では実行できない。本番・テストのデータベースには入らない

---

## 7. 運用

| 項目 | 内容 |
|------|------|
| テーブルの変更 | 必ず Rails のマイグレーションで行い、データベースを直接変更しない |
| バックアップ | 学習用のため取らない。AWS の環境を削除すると RDS のデータも消える（[要件定義書](requirements.md) 3-7） |
| ローカルのデータ | Docker Compose のボリュームに保存する。ボリュームを消すとデータも消える |
