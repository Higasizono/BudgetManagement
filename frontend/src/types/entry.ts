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
