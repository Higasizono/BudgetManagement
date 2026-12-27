import { toMonthKey, type YearMonth } from './format'

/** 明細に登録できる日付の範囲（YYYY-MM-DD。機能要件 2-1。サーバー側と同じ） */
export const MIN_DATE = '2000-01-01'
export const MAX_DATE = '2099-12-31'

/** 明細を登録できる範囲の月か */
export function isMonthInRange(month: YearMonth): boolean {
  const key = toMonthKey(month)
  return key >= MIN_DATE.slice(0, 7) && key <= MAX_DATE.slice(0, 7)
}
