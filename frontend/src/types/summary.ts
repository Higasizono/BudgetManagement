/** 1 か月分の集計（GET /api/summary）。金額は円 */
export interface Summary {
  /** 収入合計 */
  income: number
  /** 支出合計 */
  expense: number
  /** 収支（収入 − 支出）。マイナスのこともある */
  balance: number
}
