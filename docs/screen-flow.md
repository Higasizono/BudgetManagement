# 画面遷移図

| 項目 | 内容 |
|------|------|
| 文書バージョン | 1.4 |
| 作成日 | 2026-12-28 |
| 更新日 | 2026-12-28 |
| 作成者 | Higasizono |

> **注記（v1.1での変更点）**: 実装に合わせて、完了メッセージ・明細が存在しないとき（404）・削除後のフォーカスを追記した。未実装の部分を明記した。

> **注記（v1.2での変更点）**: 編集・削除する明細がすでに存在しないとき（404）に、一覧を取得し直すようにした。

> **注記（v1.3での変更点）**: 月次集計を実装したため、未実装の注記を外した。

> **注記（v1.4での変更点）**: 予算を実装したため、未実装の注記を外した。完了メッセージと、入力中の月の切り替えを追記した。

本書の UC 番号は [機能要件](functional-requirements.md)、画面・ダイアログは [画面要件](screen-requirements.md) に対応する。

> **実装状況**: カテゴリ別集計・グラフ（直近 6 か月の収支を含む）は未実装で、まだ取得しない。詳細は[機能一覧](features.md) の「実装状況」を参照。

---

## 1. 画面・ダイアログ間の遷移

ページはトップページの 1 つのみで、ページ間の遷移はない。明細の入力と削除の確認は、トップページの上にダイアログを重ねて表示する。

```mermaid
flowchart TD
    Start([アプリ起動]) --> Top

    Top["トップページ (/)<br/>当月を表示"]
    EntryDialog["明細入力ダイアログ"]
    ConfirmDialog["削除確認ダイアログ"]

    Top -->|"「＋ 明細を追加」<br/>明細の「編集」"| EntryDialog
    EntryDialog -->|"登録・保存の成功<br/>キャンセル / Esc"| Top

    Top -->|"明細の「削除」<br/>「予算を削除」"| ConfirmDialog
    ConfirmDialog -->|"削除の成功<br/>キャンセル / Esc"| Top

    Top -->|ページの再読み込み| Top
```

- ページを再読み込みすると、表示月は当月に戻る
- ダイアログを閉じると、フォーカスはダイアログを開いたボタンに戻る。明細を削除したときや、日付を別の月に変えて行がなくなったときは「＋ 明細を追加」ボタンに移る

---

## 2. 初期表示と月の切り替え（UC-01）

```mermaid
flowchart TD
    Open([ページを開く]) --> SetMonth["表示月を当月にする"]
    SetMonth --> Fetch["表示月の明細・集計・予算・<br/>カテゴリ別集計・直近 6 か月の収支を取得<br/>（各エリアに「読み込み中...」）"]
    Fetch -->|成功| Show["各エリアを表示"]
    Fetch -->|API 失敗| FetchError["画面上部に<br/>「データの取得に失敗しました」<br/>（明細一覧・集計・予算は表示しない）"]

    Show --> ClickMonth["「◀ 前月」/「翌月 ▶」クリック"]
    FetchError --> ClickMonth
    ClickMonth --> ChangeMonth["表示月を 1 か月前後に変え<br/>見出しの年月を更新"]
    ChangeMonth --> Fetch

    Show --> Empty{"明細が 0 件？"}
    Empty -->|はい| EmptyView["「この月の明細はありません」<br/>「この月の支出はありません」<br/>集計は 0 円"]
```

---

## 3. 明細の登録・編集（UC-02 / UC-03）

```mermaid
flowchart TD
    Top[トップページ]

    Top --> ClickAdd["「＋ 明細を追加」クリック"]
    Top --> ClickEdit["明細の「編集」クリック"]

    ClickAdd --> OpenNew["明細入力ダイアログを開く（登録モード）<br/>日付・収支区分に初期値<br/>日付にフォーカス"]
    ClickEdit --> OpenEdit["明細入力ダイアログを開く（編集モード）<br/>明細の内容を入れた状態<br/>日付にフォーカス"]

    OpenNew --> Input["入力・変更する"]
    OpenEdit --> Input

    Input -->|収支区分を切り替え| SwitchKind["カテゴリの選択肢を入れ替え<br/>カテゴリを未選択に戻す"]
    SwitchKind --> Input

    Input -->|"キャンセル / Esc"| Close["ダイアログを閉じる<br/>（保存しない）"]
    Close --> Top

    Input -->|"「登録」/「保存」クリック<br/>Enter"| Validate{"入力チェック"}
    Validate -->|NG| InputError["入力欄の直下にエラー表示"]
    InputError --> Input

    Validate -->|OK| Save["API で保存"]
    Save -->|"422（サーバー側の入力エラー）"| InputError
    Save -->|"API 失敗"| SaveError["ダイアログ内にエラー表示<br/>（404 は「明細が見つかりません」とし、一覧を再取得）<br/>入力内容は残す"]
    SaveError --> Input
    Save -->|成功| Done["ダイアログを閉じ<br/>完了メッセージを約 4 秒間表示"]
    Done --> Refetch["表示月のデータを再取得して表示"]
    Refetch --> Top
```

- 表示月以外の日付で登録・変更した明細は、表示中の一覧には出ない（表示月は変えない）
- 「登録」「保存」ボタンは、必須項目が未入力の間と送信中は押せない。送信中は「キャンセル」と Esc でも閉じない

---

## 4. 明細の削除（UC-04）

```mermaid
flowchart TD
    Top[トップページ]

    Top --> ClickDelete["明細の「削除」クリック"]
    ClickDelete --> Confirm{"削除確認ダイアログ<br/>「明細を削除しますか？」<br/>「キャンセル」にフォーカス"}
    Confirm -->|"キャンセル / Esc"| Top
    Confirm -->|削除する| Delete["API で削除"]
    Delete -->|API 失敗| DeleteError["ダイアログ内にエラー表示<br/>（404 は「明細が見つかりません」とし、一覧を再取得）"]
    DeleteError --> Confirm
    Delete -->|成功| Refetch["ダイアログを閉じ<br/>完了メッセージを約 4 秒間表示<br/>表示月のデータを再取得して表示"]
    Refetch --> Top
```

- 削除の送信中は、「削除する」「キャンセル」を押せず、Esc でも閉じない

---

## 5. 予算の設定・変更・削除（UC-05 / UC-06）

```mermaid
flowchart TD
    Top[トップページ]

    Top --> State{"予算の状態"}
    State -->|未設定| NotSet["「予算は未設定です」<br/>「予算を設定」ボタン"]
    State -->|設定済み| IsSet["予算・残り（または超過）・消化率<br/>「予算を変更」「予算を削除」ボタン"]

    NotSet -->|"「予算を設定」クリック"| Editing
    IsSet -->|"「予算を変更」クリック"| Editing

    Editing["予算エリアを入力中にする<br/>金額の入力欄にフォーカス"]
    Editing -->|"キャンセル / Esc<br/>月の切り替え"| Top
    Editing -->|"Enter / 「保存」クリック"| Validate{"入力チェック"}
    Validate -->|NG| InputError["入力欄の直下にエラー表示"]
    InputError --> Editing
    Validate -->|OK| Save["API で保存"]
    Save -->|"API 失敗"| SaveError["入力欄の直下にエラー表示<br/>入力内容は残す"]
    SaveError --> Editing
    Save -->|成功| Refetch["完了メッセージを約 4 秒間表示<br/>表示月のデータを再取得して表示"]
    Refetch --> Top

    IsSet -->|"「予算を削除」クリック"| Confirm{"削除確認ダイアログ<br/>「予算を削除しますか？」"}
    Confirm -->|"キャンセル / Esc"| Top
    Confirm -->|削除する| Delete["API で削除"]
    Delete -->|API 失敗| DeleteError["ダイアログ内にエラー表示"]
    DeleteError --> Confirm
    Delete -->|成功| Refetch
```

---

## 6. データ保存タイミング

画面への反映は、保存の成功後に表示月のデータを再取得して行う。成功前に画面へ反映することはしない。

| 操作 | 保存タイミング | 保存後の画面更新 |
|------|--------------|----------------|
| 明細の登録 | 「登録」クリック / Enter で確定したとき | 表示月のデータを再取得 |
| 明細の編集 | 「保存」クリック / Enter で確定したとき | 表示月のデータを再取得 |
| 明細の削除 | 削除確認ダイアログで「削除する」をクリックしたとき | 表示月のデータを再取得 |
| 予算の設定・変更 | 「保存」クリック / Enter で確定したとき | 表示月のデータを再取得 |
| 予算の削除 | 削除確認ダイアログで「削除する」をクリックしたとき | 表示月のデータを再取得 |
| 表示月の切り替え | 保存しない（取得のみ） | 切り替えた月のデータを取得 |
