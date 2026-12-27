# 収入・支出の明細 1 件。
#
# エラーメッセージは機能要件 2-1 の文言に合わせ、API のフィールド名（occurred_on / kind / category_id /
# amount / memo）にひも付ける。1 つのフィールドには 1 つのメッセージだけを出す。
class Entry < ApplicationRecord
  KINDS = Category::KINDS
  MIN_DATE = Date.new(2000, 1, 1)
  MAX_DATE = Date.new(2099, 12, 31)
  MIN_AMOUNT = 1
  MAX_AMOUNT = 9_999_999
  MAX_MEMO_LENGTH = 100

  MESSAGES = {
    occurred_on_blank: "日付を入力してください",
    occurred_on_invalid: "日付が正しくありません",
    kind: "収支区分を選択してください",
    category_blank: "カテゴリを選択してください",
    category_mismatch: "収支区分に合ったカテゴリを選択してください",
    amount_blank: "金額を入力してください",
    amount_invalid: "金額は 1〜9,999,999 円の整数で入力してください",
    memo_too_long: "メモは 100 文字以内で入力してください"
  }.freeze

  belongs_to :category, optional: true # 存在チェックは validate_category で日本語のメッセージを出す

  validates :kind, inclusion: { in: KINDS, message: MESSAGES[:kind] }
  validates :memo, length: { maximum: MAX_MEMO_LENGTH, message: MESSAGES[:memo_too_long] }
  validate :validate_occurred_on
  validate :validate_category
  validate :validate_amount

  # 前後の空白を除き、空なら NULL にする。
  normalizes :memo, with: ->(memo) { memo.strip.presence }

  # 指定した月（その月の 1 日〜末日）の明細。インデックスを使えるよう、日付の範囲で絞り込む。
  scope :in_month, ->(month) { where(occurred_on: month.beginning_of_month..month.end_of_month) }
  # 日付の新しい順。同じ日付は登録の新しい順。
  scope :latest_first, -> { order(occurred_on: :desc, created_at: :desc, id: :desc) }

  private

  def validate_occurred_on
    raw = occurred_on_before_type_cast
    if raw.blank?
      errors.add(:occurred_on, MESSAGES[:occurred_on_blank])
    elsif occurred_on.nil? || !occurred_on.between?(MIN_DATE, MAX_DATE)
      # "2026-02-30" のような実在しない日付は、型変換で nil になる
      errors.add(:occurred_on, MESSAGES[:occurred_on_invalid])
    end
  end

  def validate_category
    if category.nil?
      errors.add(:category_id, MESSAGES[:category_blank])
    elsif KINDS.include?(kind) && kind != category.kind
      errors.add(:category_id, MESSAGES[:category_mismatch])
    end
  end

  def validate_amount
    raw = amount_before_type_cast
    if raw.blank?
      errors.add(:amount, MESSAGES[:amount_blank])
    elsif !integer_in_range?(raw)
      errors.add(:amount, MESSAGES[:amount_invalid])
    end
  end

  # "1.5" や "abc" は、型変換で 1 や 0 になってしまうため、変換前の値で整数かを判定する
  def integer_in_range?(raw)
    value = raw.is_a?(Integer) ? raw : Integer(raw.to_s, 10)
    value.between?(MIN_AMOUNT, MAX_AMOUNT)
  rescue ArgumentError, TypeError
    false
  end
end
