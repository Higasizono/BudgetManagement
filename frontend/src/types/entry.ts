/** 収支区分 */
export type EntryKind = 'income' | 'expense'

/** 明細 1 件（GET /api/entries の要素） */
export interface Entry {
  id: number
  /** 日付（YYYY-MM-DD） */
  occurred_on: string
  kind: EntryKind
  category_id: number
  category_name: string
  /** 金額（円） */
  amount: number
  memo: string | null
}

/** 明細の登録・編集で API に送る値（POST /api/entries・PATCH /api/entries/:id の entry） */
export interface EntryInput {
  occurred_on: string
  kind: EntryKind
  category_id: number
  amount: number
  memo: string
}

/** 入力欄の名前（API のフィールド名と同じ） */
export type EntryField = keyof EntryInput

/** 入力欄ごとのエラーメッセージ */
export type EntryErrors = Partial<Record<EntryField, string>>
