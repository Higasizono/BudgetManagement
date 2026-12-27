import type { Entry } from '@/types/entry'
import { getJson } from './client'

/** 指定した月（YYYY-MM）の明細一覧を取得する */
export function fetchEntries(month: string): Promise<Entry[]> {
  return getJson<Entry[]>(`/api/entries?month=${encodeURIComponent(month)}`)
}
