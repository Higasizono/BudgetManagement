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

/** 年月を months か月ずらす（マイナスで過去） */
export function shiftMonth({ year, month }: YearMonth, months: number): YearMonth {
  const index = year * 12 + (month - 1) + months
  return { year: Math.floor(index / 12), month: (index % 12) + 1 }
}

/** ブラウザの日付での当月 */
export function currentMonth(today: Date = new Date()): YearMonth {
  return { year: today.getFullYear(), month: today.getMonth() + 1 }
}
