const MIN_AMOUNT = 1
const MAX_AMOUNT = 9_999_999

/**
 * 金額の入力欄の文字列を整える（全角は半角に直し、カンマなど数字以外を取り除く）。
 * 小数点とマイナスは残し、isValidAmount でエラーにする。取り除くと「1.5」が「15」のように別の金額になるため
 */
export function normalizeAmountInput(value: string): string {
  return value
    .replace(/[０-９]/g, (c) => String.fromCharCode(c.charCodeAt(0) - 0xfee0))
    .replace(/[．。]/g, '.')
    .replace(/[－−ー]/g, '-')
    .replace(/[^\d.-]/g, '')
}

/** 明細・予算の金額として正しいか（1〜9,999,999 の整数。サーバー側と同じ） */
export function isValidAmount(value: string): boolean {
  if (!/^\d+$/.test(value)) return false
  const amount = Number(value)
  return amount >= MIN_AMOUNT && amount <= MAX_AMOUNT
}
