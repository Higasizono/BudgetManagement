# 月ごとの支出予算。1 か月に 0 件または 1 件。
class Budget < ApplicationRecord
  MIN_MONTH = Date.new(2000, 1, 1)
  MAX_MONTH = Date.new(2099, 12, 1)

  MESSAGES = {
    target_month: "対象の月が正しくありません",
    amount: "予算は 1〜9,999,999 円の整数で入力してください"
  }.freeze

  # 対象年月は、その月の 1 日で持つ。
  normalizes :target_month, with: ->(date) { date.beginning_of_month }

  validates :target_month, inclusion: { in: MIN_MONTH..MAX_MONTH, message: MESSAGES[:target_month] },
                           uniqueness: true
  validates :amount, numericality: { only_integer: true, in: 1..9_999_999, message: MESSAGES[:amount] }
end
