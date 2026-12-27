const MIN_AMOUNT = 1
const MAX_AMOUNT = 9_999_999

/** 入力された文字列を数字だけにする（全角数字は半角に直す） */
export function toDigits(value: string): string {
  return value
    .replace(/[０-９]/g, (c) => String.fromCharCode(c.charCodeAt(0) - 0xfee0))
    .replace(/\D/g, '')
}

/** 明細・予算の金額として正しいか（1〜9,999,999 の整数。サーバー側と同じ） */
export function isValidAmount(value: string): boolean {
  if (!/^\d+$/.test(value)) return false
  const amount = Number(value)
  return amount >= MIN_AMOUNT && amount <= MAX_AMOUNT
}
