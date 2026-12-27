import type { Budget } from '@/types/budget'
import { deleteResource, getJson, putJson } from './client'

const path = (month: string) => `/api/budget?month=${encodeURIComponent(month)}`

/** 指定した月（YYYY-MM）の予算を取得する */
export function fetchBudget(month: string): Promise<Budget> {
  return getJson<Budget>(path(month))
}

/** 指定した月の予算を保存する。設定済みなら上書きする */
export function saveBudget(month: string, amount: number): Promise<Budget> {
  return putJson<Budget>(path(month), { budget: { amount } })
}

/** 指定した月の予算を削除し、未設定に戻す */
export function deleteBudget(month: string): Promise<void> {
  return deleteResource(path(month))
}
