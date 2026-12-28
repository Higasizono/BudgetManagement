/**
 * 支出カテゴリの色。月ごとに見比べやすいよう、金額の順ではなくカテゴリごとに固定する。
 * カテゴリは固定（backend/db/seeds.rb）なので、名前で対応させる
 */
const CATEGORY_COLORS: Record<string, string> = {
  食費: '#257de0',
  日用品: '#f47230',
  交通費: '#00b894',
  住居費: '#f2a600',
  水道光熱費: '#ee7fac',
  通信費: '#008a17',
  娯楽費: '#6a4ce2',
  医療費: '#ec4647',
}

/** 「その他」と、上にないカテゴリの色 */
const OTHER_COLOR = '#8a8a8a'

export function categoryColor(name: string): string {
  return CATEGORY_COLORS[name] ?? OTHER_COLOR
}
