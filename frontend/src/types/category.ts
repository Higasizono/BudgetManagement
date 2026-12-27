import type { EntryKind } from './entry'

/** カテゴリ 1 件（GET /api/categories の要素） */
export interface Category {
  id: number
  kind: EntryKind
  name: string
  /** 収支区分内の表示順（1 始まり） */
  position: number
}
