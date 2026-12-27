import type { Category } from '@/types/category'
import { getJson } from './client'

/** カテゴリ一覧を取得する（支出 → 収入、表示順） */
export function fetchCategories(): Promise<Category[]> {
  return getJson<Category[]>('/api/categories')
}
