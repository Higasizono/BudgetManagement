import type { MonthlyBalance } from '@/types/monthlyTrend'
import { getJson } from './client'

/** 指定した月（YYYY-MM）までの直近 6 か月の収支を、古い順に取得する */
export function fetchMonthlyTrend(month: string): Promise<MonthlyBalance[]> {
  return getJson<MonthlyBalance[]>(`/api/monthly_trend?month=${encodeURIComponent(month)}`)
}
