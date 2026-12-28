/** 1 か月分の収支（GET /api/monthly_trend の要素）。金額は円 */
export interface MonthlyBalance {
  /** 年月（YYYY-MM） */
  month: string
  /** 収入合計 */
  income: number
  /** 支出合計 */
  expense: number
  /** 収支（収入 − 支出）。マイナスのこともある */
  balance: number
}
