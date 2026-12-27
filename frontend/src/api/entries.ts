import type { Entry, EntryInput } from '@/types/entry'
import { deleteResource, getJson, patchJson, postJson } from './client'

/** 指定した月（YYYY-MM）の明細一覧を取得する */
export function fetchEntries(month: string): Promise<Entry[]> {
  return getJson<Entry[]>(`/api/entries?month=${encodeURIComponent(month)}`)
}

/** 明細を 1 件登録する */
export function createEntry(input: EntryInput): Promise<Entry> {
  return postJson<Entry>('/api/entries', { entry: input })
}

/** 登録済みの明細を更新する */
export function updateEntry(id: number, input: EntryInput): Promise<Entry> {
  return patchJson<Entry>(`/api/entries/${id}`, { entry: input })
}

/** 明細を 1 件削除する */
export function deleteEntry(id: number): Promise<void> {
  return deleteResource(`/api/entries/${id}`)
}
