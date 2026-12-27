# 収入・支出の明細 1 件。
class Entry < ApplicationRecord
  KINDS = Category::KINDS
  MIN_DATE = Date.new(2000, 1, 1)
  MAX_DATE = Date.new(2099, 12, 31)

  belongs_to :category

  validates :occurred_on, presence: true
  validates :occurred_on, comparison: { greater_than_or_equal_to: MIN_DATE, less_than_or_equal_to: MAX_DATE },
                          allow_nil: true
  validates :kind, inclusion: { in: KINDS }
  validates :amount, numericality: { only_integer: true, greater_than_or_equal_to: 1, less_than_or_equal_to: 9_999_999 }
  validates :memo, length: { maximum: 100 }
  validate :kind_matches_category

  # 前後の空白を除き、空なら NULL にする。
  normalizes :memo, with: ->(memo) { memo.strip.presence }

  # 指定した月（その月の 1 日〜末日）の明細。インデックスを使えるよう、日付の範囲で絞り込む。
  scope :in_month, ->(month) { where(occurred_on: month.beginning_of_month..month.end_of_month) }
  # 日付の新しい順。同じ日付は登録の新しい順。
  scope :latest_first, -> { order(occurred_on: :desc, created_at: :desc, id: :desc) }

  private

  def kind_matches_category
    return if category.nil? || kind == category.kind

    errors.add(:category, "収支区分に合ったカテゴリを選択してください")
  end
end
