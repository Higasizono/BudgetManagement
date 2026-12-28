# ER図（データモデル設計）

| 項目 | 内容 |
|------|------|
| 文書バージョン | 1.6 |
| 作成日 | 2026-12-28 |
| 更新日 | 2026-12-29 |
| 作成者 | Higasizono |

> **注記（v1.1での変更点）**: [データベース設計](database-design.md) を作成したため、冒頭の説明からリンクした。

> **注記（v1.2での変更点）**: `budgets` テーブルと集計が未実装であることを明記した。

> **注記（v1.3での変更点）**: 月次集計を実装したため、未実装の注記を外した。

> **注記（v1.4での変更点）**: `budgets` テーブルを作成したため、未作成の注記を外した。

> **注記（v1.5での変更点）**: カテゴリ別の支出集計と円グラフを実装したため、未実装の注記を外した。

> **注記（v1.6での変更点）**: 直近 6 か月の収支の棒グラフと表を実装したため、未実装の注記を外した。

本書は [要件定義書](requirements.md)・[機能要件](functional-requirements.md) をもとに、データベースに持つデータの形を定める。データベースは MySQL 8.4 を使い、テーブルは Rails（ActiveRecord）の命名規則に従う。DDL・インデックスは [データベース設計](database-design.md) で定める。

---

## 1. ER図

```mermaid
erDiagram
    categories {
        bigint      id          PK  "主キー"
        varchar(10) kind            "収支区分（income / expense）"
        varchar(20) name            "カテゴリ名"
        int         position        "収支区分内の表示順"
        datetime    created_at      "作成日時"
        datetime    updated_at      "更新日時"
    }

    entries {
        bigint       id          PK  "主キー"
        date         occurred_on     "日付"
        varchar(10)  kind            "収支区分（income / expense）"
        bigint       category_id FK  "カテゴリのID"
        int          amount          "金額（円）"
        varchar(100) memo            "メモ（任意）"
        datetime     created_at      "作成日時"
        datetime     updated_at      "更新日時"
    }

    budgets {
        bigint   id           PK  "主キー"
        date     target_month     "対象年月（月の 1 日で持つ）"
        int      amount           "支出予算（円）"
        datetime created_at       "作成日時"
        datetime updated_at       "更新日時"
    }

    categories ||--o{ entries : "1つのカテゴリは0以上の明細に使われる"
```

`budgets` はどのテーブルとも関連を持たない（月ごとに独立した 1 件）。

---

## 2. エンティティ定義

### categories（カテゴリ）

固定カテゴリを持つ。画面から追加・変更・削除はせず、初期データ（`db/seeds.rb`）で投入する。

| カラム名 | 型 | NOT NULL | デフォルト | 説明 |
|----------|----|----------|-----------|------|
| id | BIGINT | ○ | AUTO_INCREMENT | 主キー |
| kind | VARCHAR(10) | ○ | — | 収支区分。`income`（収入）/ `expense`（支出）のいずれか |
| name | VARCHAR(20) | ○ | — | カテゴリ名（例: 食費）。同じ収支区分の中で重複しない |
| position | INT | ○ | — | 収支区分内の表示順（1 始まり）。セレクトボックスの並び順に使う |
| created_at | DATETIME(6) | ○ | — | 作成日時（Rails が設定） |
| updated_at | DATETIME(6) | ○ | — | 最終更新日時（Rails が設定） |

**初期データ**

| kind | position と name |
|------|------------------|
| expense | 1 食費 / 2 日用品 / 3 交通費 / 4 住居費 / 5 水道光熱費 / 6 通信費 / 7 娯楽費 / 8 医療費 / 9 その他 |
| income | 1 給与 / 2 賞与 / 3 副収入 / 4 その他 |

### entries（明細）

収入・支出の 1 件ごとの記録。

| カラム名 | 型 | NOT NULL | デフォルト | 説明 |
|----------|----|----------|-----------|------|
| id | BIGINT | ○ | AUTO_INCREMENT | 主キー |
| occurred_on | DATE | ○ | — | 日付。2000-01-01〜2099-12-31 |
| kind | VARCHAR(10) | ○ | — | 収支区分。`income` / `expense` のいずれか。`categories.kind` と一致すること |
| category_id | BIGINT | ○ | — | 外部キー → categories.id |
| amount | INT | ○ | — | 金額（円）。1〜9,999,999 の整数 |
| memo | VARCHAR(100) | — | NULL | メモ。前後の空白を除去して保存し、空の場合は NULL |
| created_at | DATETIME(6) | ○ | — | 作成日時（Rails が設定）。同じ日付の明細の並び順に使う |
| updated_at | DATETIME(6) | ○ | — | 最終更新日時（Rails が設定） |

- 日付のカラム名は、SQL のキーワードと重ならないよう `date` ではなく `occurred_on` とする（Rails の日付カラムの慣習 `〜_on` に合わせる）
- `kind` は `categories.kind` から求められるが、月次集計を `entries` だけで行えるよう明細にも持つ。食い違いはモデルのバリデーション（[機能要件](functional-requirements.md) 2-1「収支区分に合ったカテゴリを選択してください」）で防ぐ

### budgets（予算）

月ごとの支出予算。1 か月に 0 件または 1 件。

| カラム名 | 型 | NOT NULL | デフォルト | 説明 |
|----------|----|----------|-----------|------|
| id | BIGINT | ○ | AUTO_INCREMENT | 主キー |
| target_month | DATE | ○ | — | 対象年月。その月の 1 日で持つ（例: 2026年12月 → 2026-12-01）。重複しない |
| amount | INT | ○ | — | 支出予算（円）。1〜9,999,999 の整数 |
| created_at | DATETIME(6) | ○ | — | 作成日時（Rails が設定） |
| updated_at | DATETIME(6) | ○ | — | 最終更新日時（Rails が設定） |

- 年月を文字列（`'2026-12'`）ではなく DATE で持つのは、日付の範囲チェックと並び替えをデータベースの型に任せるため

---

## 3. リレーション定義

| 関係 | 種別 | 説明 |
|------|------|------|
| categories → entries | 1対多（1:N） | 1 つのカテゴリは複数の明細に使われる。明細は必ず 1 つのカテゴリを持つ |
| budgets | 関連なし | 対象年月で明細と対応させる（外部キーは持たない） |

**削除時の方針**

| 操作 | 結果 |
|------|------|
| categories を削除 | 明細から使われているカテゴリは削除できない（RESTRICT）。画面から削除する機能もない |
| entries を削除 | 単独で削除（影響なし） |
| budgets を削除 | 単独で削除（影響なし）。その月は予算未設定になる |

---

## 4. 集計値の扱い

月次集計・カテゴリ別集計・直近 6 か月の収支・予算の残り金額と消化率は、テーブルに保存しない。表示のたびに `entries` から計算する。

| 表示する値 | 計算方法 |
|------------|----------|
| 収入合計・支出合計（M-01 / M-02） | 表示月の `entries` を `kind` ごとに `amount` を合計する |
| 収支（M-03） | 収入合計 − 支出合計 |
| カテゴリ別支出合計（T-01） | 表示月の `kind = 'expense'` の `entries` を `category_id` ごとに合計する |
| 直近 6 か月の収支（G-02） | 表示月を含む 6 か月分の `entries` を、月と `kind` ごとに合計する |
| 残り金額・消化率（B-03） | 表示月の `budgets.amount` と支出合計から計算する |

保存しない理由: 明細を登録・編集・削除するたびに集計値を更新する処理が要らず、集計値と明細が食い違うこともないため。明細は個人の 1 か月分で多くても数百件の想定で、毎回計算しても [要件定義書](requirements.md) 3-2 の応答時間に収まる。

---

## 5. 将来の拡張ポイント（現スコープ外）

[要件定義書](requirements.md) 4 章でスコープ外とした機能を追加する場合に、想定される変更。

```
ユーザー認証・複数ユーザー
└── users テーブルを追加し、entries・budgets に user_id（FK → users.id）を追加する

カテゴリの追加・変更・削除
└── categories に削除済みフラグを追加し、使われているカテゴリは非表示にするだけにする

カテゴリ別の予算
└── budgets に category_id（FK → categories.id、NULL は月全体の予算）を追加する

定期的な収支の自動登録
└── recurring_entries テーブル（毎月の日付・収支区分・カテゴリ・金額）を追加する
```
