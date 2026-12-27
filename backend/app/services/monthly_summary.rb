# 1 か月分の収入合計・支出合計・収支を計算する。
class MonthlySummary
  # month は、その月に含まれる日付
  def initialize(month)
    @month = month
  end

  def income
    totals.fetch("income", 0)
  end

  def expense
    totals.fetch("expense", 0)
  end

  # 収支（収入 − 支出）。支出のほうが多いときはマイナスになる
  def balance
    income - expense
  end

  private

  # 明細がない収支区分は、結果に含まれない
  def totals
    @totals ||= Entry.in_month(@month).group(:kind).sum(:amount)
  end
end
