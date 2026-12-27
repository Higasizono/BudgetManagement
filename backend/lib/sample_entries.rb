# 当月を含む直近 6 か月分の明細を作る。毎回同じ内容になるよう、乱数は使わない。
class SampleEntries
  def initialize(today)
    @today = today
  end

  def replace_all
    rows = build_rows
    Entry.transaction do
      Entry.delete_all
      rows.each { |row| Entry.create!(row) }
    end
    rows.size
  end

  private

  def build_rows
    rows = []
    5.downto(0) do |i|
      month = @today.months_ago(i).beginning_of_month
      add = ->(day, kind, name, amount, memo = nil) do
        date = month.change(day: [ day, month.end_of_month.day ].min)
        rows << { occurred_on: date, kind: kind, category: category(kind, name), amount: amount, memo: memo }
      end

      add.call(25, "income", "給与", 250_000)
      add.call(10, "income", "賞与", 300_000) if [ 6, 12 ].include?(month.month)
      add.call(20, "income", "副収入", 15_000 + i * 1000, "フリマアプリの売上") if i.even?
      add.call(27, "expense", "住居費", 80_000, "家賃")
      add.call(12, "expense", "水道光熱費", 9_200 + i * 450, "電気・ガス")
      add.call(15, "expense", "通信費", 6_480, "スマートフォン")
      add.call(3, "expense", "食費", 3_480, "スーパー")
      add.call(9, "expense", "食費", 1_200, "ランチ")
      add.call(18, "expense", "食費", 5_420, "まとめ買い")
      add.call(28, "expense", "食費", 860, "コンビニ")
      add.call(7, "expense", "日用品", 1_980, "洗剤・ティッシュ")
      add.call(14, "expense", "交通費", 2_400 + i * 200, "定期外の電車代")
      add.call(22, "expense", "娯楽費", 8_000, "映画とディナー。友人の誕生日のお祝いで、少し奮発してコース料理にした")
      add.call(5, "expense", "医療費", 3_200, "歯医者") if i % 3 == 1
    end
    rows
  end

  def category(kind, name)
    @categories ||= Category.all.index_by { |c| [ c.kind, c.name ] }
    @categories.fetch([ kind, name ])
  end
end
