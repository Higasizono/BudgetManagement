module Api
  class EntriesController < ApplicationController
    MONTH_FORMAT = /\A(\d{4})-(\d{2})\z/
    MONTH_RANGE = Date.new(2000, 1, 1)..Date.new(2099, 12, 1)

    rescue_from ActiveRecord::RecordNotFound, with: :render_not_found

    before_action :set_entry, only: [ :update, :destroy ]

    # GET /api/entries?month=YYYY-MM
    def index
      month = parse_month(params[:month])
      return render_bad_request("month は YYYY-MM 形式（2000-01〜2099-12）で指定してください") if month.nil?

      entries = Entry.in_month(month).latest_first.includes(:category)
      render json: entries.map { |entry| entry_json(entry) }
    end

    # POST /api/entries
    # 本文: { "entry": { "occurred_on", "kind", "category_id", "amount", "memo" } }
    def create
      entry = Entry.new(entry_params)
      if entry.save
        render json: entry_json(entry), status: :created
      else
        render json: { errors: entry.errors.to_hash }, status: :unprocessable_content
      end
    end

    # PATCH /api/entries/:id
    # 本文は POST と同じ。送られた項目だけを更新する
    def update
      if @entry.update(entry_params)
        render json: entry_json(@entry)
      else
        render json: { errors: @entry.errors.to_hash }, status: :unprocessable_content
      end
    end

    # DELETE /api/entries/:id
    def destroy
      @entry.destroy!
      head :no_content
    end

    private

    def set_entry
      @entry = Entry.find(params[:id])
    end

    def entry_params
      params.expect(entry: [ :occurred_on, :kind, :category_id, :amount, :memo ])
    end

    def parse_month(value)
      match = MONTH_FORMAT.match(value.to_s)
      return nil if match.nil?

      month = Date.new(match[1].to_i, match[2].to_i, 1)
      MONTH_RANGE.cover?(month) ? month : nil
    rescue Date::Error
      nil
    end

    def entry_json(entry)
      {
        id: entry.id,
        occurred_on: entry.occurred_on,
        kind: entry.kind,
        category_id: entry.category_id,
        category_name: entry.category.name,
        amount: entry.amount,
        memo: entry.memo
      }
    end

    def render_not_found
      render json: { error: "明細が見つかりません" }, status: :not_found
    end

    def render_bad_request(message)
      render json: { error: message }, status: :bad_request
    end
  end
end
