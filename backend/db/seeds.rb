# 固定カテゴリを投入する。何回実行しても同じ状態になるよう、(kind, name) で探して、なければ作る。
# 本番（RDS）でも、デプロイ時にこのファイルを実行する。明細・予算は入れない。
categories = {
  "expense" => %w[食費 日用品 交通費 住居費 水道光熱費 通信費 娯楽費 医療費 その他],
  "income" => %w[給与 賞与 副収入 その他]
}.freeze

categories.each do |kind, names|
  names.each.with_index(1) do |name, position|
    Category.find_or_create_by!(kind: kind, name: name) do |category|
      category.position = position
    end
  end
end
