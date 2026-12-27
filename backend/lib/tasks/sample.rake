namespace :db do
  desc "開発用のサンプル明細（直近 6 か月分）を投入する。既存の明細はすべて消える"
  task sample: :environment do
    abort "db:sample は開発環境でのみ実行できます（RAILS_ENV=#{Rails.env}）" unless Rails.env.development?

    load Rails.root.join("db/seeds.rb")
    count = SampleEntries.new(Date.current).replace_all
    puts "サンプル明細を #{count} 件投入しました（#{Date.current.months_ago(5).strftime('%Y-%m')}〜#{Date.current.strftime('%Y-%m')}）"
  end
end
