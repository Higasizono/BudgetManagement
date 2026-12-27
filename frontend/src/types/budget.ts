/** 1 か月分の支出予算（/api/budget） */
export interface Budget {
  /** 予算（円）。未設定なら null */
  amount: number | null
}
