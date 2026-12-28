/** 年と月（1〜12） */
export interface YearMonth {
  year: number
  month: number
}

const yenFormatter = new Intl.NumberFormat('ja-JP')

/** 金額を「1,200円」の形にする。マイナスは先頭に「−」を付ける */
export function formatYen(amount: number): string {
  const sign = amount < 0 ? '−' : ''
  return `${sign}${yenFormatter.format(Math.abs(amount))}円`
}

/** 日付（YYYY-MM-DD）を「2026/12/28」の形にする */
export function formatDate(date: string): string {
  return date.replaceAll('-', '/')
}

/** 年月を見出し用の「2026年12月」の形にする */
export function formatMonthHeading({ year, month }: YearMonth): string {
  return `${year}年${month}月`
}

/** 年月を API に渡す「2026-12」の形にする */
export function toMonthKey({ year, month }: YearMonth): string {
  return `${year}-${String(month).padStart(2, '0')}`
}

/** API が返す「2026-12」の形を年月にする */
export function parseMonthKey(key: string): YearMonth {
  const [year, month] = key.split('-').map(Number)
  return { year: year!, month: month! }
}

/** 年月を months か月ずらす（マイナスで過去） */
export function shiftMonth({ year, month }: YearMonth, months: number): YearMonth {
  const index = year * 12 + (month - 1) + months
  return { year: Math.floor(index / 12), month: (index % 12) + 1 }
}

/** ブラウザの日付での当月 */
export function currentMonth(today: Date = new Date()): YearMonth {
  return { year: today.getFullYear(), month: today.getMonth() + 1 }
}

/** 日付を input[type=date] の値（YYYY-MM-DD、ブラウザの時刻）にする */
export function toDateValue(date: Date): string {
  const pad = (n: number) => String(n).padStart(2, '0')
  return `${date.getFullYear()}-${pad(date.getMonth() + 1)}-${pad(date.getDate())}`
}

/** 登録ダイアログの日付の初期値。表示中の月が当月なら今日、それ以外なら表示中の月の 1 日 */
export function defaultEntryDate(view: YearMonth, today: Date = new Date()): string {
  const current = currentMonth(today)
  if (current.year === view.year && current.month === view.month) return toDateValue(today)
  return `${toMonthKey(view)}-01`
}
