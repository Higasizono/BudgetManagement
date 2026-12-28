# 1 か月分の収入合計・支出合計・収支と、カテゴリ別の支出合計を計算する。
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

  # カテゴリ別の支出合計を、金額の大きい順に返す。支出のないカテゴリは含めない
  def expenses_by_category
    Entry.expense.in_month(@month).joins(:category)
         .group("categories.id", "categories.name")
         .order(Arel.sql("SUM(entries.amount) DESC"), "categories.id")
         .pluck("categories.id", "categories.name", Arel.sql("SUM(entries.amount)"))
         .map { |category_id, name, amount| { category_id: category_id, name: name, amount: amount.to_i } }
  end

  private

  # 明細がない収支区分は、結果に含まれない
  def totals
    @totals ||= Entry.in_month(@month).group(:kind).sum(:amount)
  end
end
