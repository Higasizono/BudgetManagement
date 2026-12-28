# 指定した月までの直近 6 か月の、月ごとの収入合計・支出合計・収支を計算する。
class MonthlyTrend
  MONTHS = 6

  # month は、最後の月に含まれる日付
  def initialize(month)
    @last_month = month.beginning_of_month
  end

  # 古い月から順に返す。明細がない月も 0 円として含める
  def rows
    months.map do |month|
      key = month.strftime("%Y-%m")
      income = totals.fetch([ key, "income" ], 0)
      expense = totals.fetch([ key, "expense" ], 0)
      { month: key, income: income, expense: expense, balance: income - expense }
    end
  end

  private

  def months
    (0...MONTHS).map { |index| @last_month.months_ago(MONTHS - 1 - index) }
  end

  # { ["2026-12", "income"] => 250000, ... }。明細がない月と収支区分の組は含まれない
  def totals
    @totals ||= Entry.where(occurred_on: months.first..@last_month.end_of_month)
                     .group(Arel.sql("DATE_FORMAT(occurred_on, '%Y-%m')"), :kind)
                     .sum(:amount)
  end
end
