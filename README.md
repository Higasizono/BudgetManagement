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
