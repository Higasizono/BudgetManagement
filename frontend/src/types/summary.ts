/** 1 か月分の、カテゴリ 1 つの支出合計 */
export interface CategoryExpense {
  category_id: number
  name: string
  amount: number
}

/** 1 か月分の集計（GET /api/summary）。金額は円 */
export interface Summary {
  /** 収入合計 */
  income: number
  /** 支出合計 */
  expense: number
  /** 収支（収入 − 支出）。マイナスのこともある */
  balance: number
  /** カテゴリ別の支出合計。金額の大きい順で、支出のないカテゴリは含まない */
  expenses_by_category: CategoryExpense[]
}
