ENV["BUNDLE_GEMFILE"] ||= File.expand_path("../Gemfile", __dir__)

require "bundler/setup" # Set up gems listed in the Gemfile.
require "bootsnap/setup" # Speed up boot time by caching expensive operations.

# bin/rails server は環境変数 PORT を読み、config/puma.rb の設定より優先してしまう。
# バックエンドはフロントエンドの VITE_API_BASE_URL と結びついた 3000 番で必ず動かすため、ここで固定する。
ENV["PORT"] = "3000"
