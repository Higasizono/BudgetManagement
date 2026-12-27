import type { EntryErrors, EntryField, EntryKind } from '@/types/entry'

/** 入力ダイアログの入力値（入力途中のため、すべて文字列で持つ） */
export interface EntryForm {
  occurred_on: string
  kind: EntryKind | ''
  category_id: string
  amount: string
  memo: string
}

/** エラーメッセージ（機能要件 2-1。サーバー側と同じ文言） */
export const ENTRY_MESSAGES = {
  occurredOnBlank: '日付を入力してください',
  occurredOnInvalid: '日付が正しくありません',
  kind: '収支区分を選択してください',
  category: 'カテゴリを選択してください',
  amountBlank: '金額を入力してください',
  amountInvalid: '金額は 1〜9,999,999 円の整数で入力してください',
  memoTooLong: 'メモは 100 文字以内で入力してください',
} as const

const MIN_DATE = '2000-01-01'
const MAX_DATE = '2099-12-31'
const MAX_AMOUNT = 9_999_999
const MAX_MEMO_LENGTH = 100

function isRealDate(value: string): boolean {
  const match = /^(\d{4})-(\d{2})-(\d{2})$/.exec(value)
  if (!match) return false
  const [year, month, day] = [Number(match[1]), Number(match[2]), Number(match[3])]
  const date = new Date(year, month - 1, day)
  return date.getFullYear() === year && date.getMonth() === month - 1 && date.getDate() === day
}

/** 1 つの入力欄を検証し、エラーメッセージ（なければ undefined）を返す */
export function validateEntryField(field: EntryField, form: EntryForm): string | undefined {
  switch (field) {
    case 'occurred_on':
      if (form.occurred_on === '') return ENTRY_MESSAGES.occurredOnBlank
      if (
        !isRealDate(form.occurred_on) ||
        form.occurred_on < MIN_DATE ||
        form.occurred_on > MAX_DATE
      ) {
        return ENTRY_MESSAGES.occurredOnInvalid
      }
      return undefined
    case 'kind':
      return form.kind === '' ? ENTRY_MESSAGES.kind : undefined
    case 'category_id':
      return form.category_id === '' ? ENTRY_MESSAGES.category : undefined
    case 'amount': {
      if (form.amount === '') return ENTRY_MESSAGES.amountBlank
      if (!/^\d+$/.test(form.amount)) return ENTRY_MESSAGES.amountInvalid
      const amount = Number(form.amount)
      return amount >= 1 && amount <= MAX_AMOUNT ? undefined : ENTRY_MESSAGES.amountInvalid
    }
    case 'memo':
      // サーバーは前後の空白を除いてから数えるため、ここでも同じように数える
      return [...form.memo.trim()].length > MAX_MEMO_LENGTH ? ENTRY_MESSAGES.memoTooLong : undefined
  }
}

const FIELDS: EntryField[] = ['occurred_on', 'kind', 'category_id', 'amount', 'memo']

/** すべての入力欄を検証する */
export function validateEntryForm(form: EntryForm): EntryErrors {
  const errors: EntryErrors = {}
  for (const field of FIELDS) {
    const message = validateEntryField(field, form)
    if (message) errors[field] = message
  }
  return errors
}

/** 必須項目がすべて入力されているか（「登録」「保存」ボタンを押せるか） */
export function hasRequiredValues(form: EntryForm): boolean {
  return (
    form.occurred_on !== '' && form.kind !== '' && form.category_id !== '' && form.amount !== ''
  )
}
