import type { Summary } from '@/types/summary'
import { getJson } from './client'

/** 指定した月（YYYY-MM）の収入合計・支出合計・収支を取得する */
export function fetchSummary(month: string): Promise<Summary> {
  return getJson<Summary>(`/api/summary?month=${encodeURIComponent(month)}`)
}
