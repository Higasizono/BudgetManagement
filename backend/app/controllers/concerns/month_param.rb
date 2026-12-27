# クエリの month（YYYY-MM）を受け取る API で共用する。
# before_action :set_month で @month にその月の 1 日を入れる。不正なときは 400 を返す。
module MonthParam
  MONTH_FORMAT = /\A(\d{4})-(\d{2})\z/
  MONTH_RANGE = Date.new(2000, 1, 1)..Date.new(2099, 12, 1)

  private

  def set_month
    @month = parse_month(params[:month])
    return if @month

    render json: { error: "month は YYYY-MM 形式（2000-01〜2099-12）で指定してください" }, status: :bad_request
  end

  def parse_month(value)
    match = MONTH_FORMAT.match(value.to_s)
    return nil if match.nil?

    month = Date.new(match[1].to_i, match[2].to_i, 1)
    MONTH_RANGE.cover?(month) ? month : nil
  rescue Date::Error
    nil
  end
end
