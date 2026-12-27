# 収入・支出の固定カテゴリ。初期データ（db/seeds.rb）で投入し、画面からは変更しない。
class Category < ApplicationRecord
  KINDS = %w[income expense].freeze

  has_many :entries, dependent: :restrict_with_error

  enum :kind, KINDS.index_by(&:itself), validate: true

  validates :name, presence: true, length: { maximum: 20 }, uniqueness: { scope: :kind }
  validates :position, numericality: { only_integer: true, greater_than_or_equal_to: 1 },
                       uniqueness: { scope: :kind }

  # 支出 → 収入の順に、収支区分ごとの表示順で並べる。
  scope :ordered, -> { in_order_of(:kind, %w[expense income]).order(:position) }
end
