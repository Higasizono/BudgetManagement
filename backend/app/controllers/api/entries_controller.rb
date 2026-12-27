module Api
  class EntriesController < ApplicationController
    include MonthParam

    rescue_from ActiveRecord::RecordNotFound, with: :render_not_found

    before_action :set_month, only: :index
    before_action :set_entry, only: [ :update, :destroy ]

    # GET /api/entries?month=YYYY-MM
    def index
      entries = Entry.in_month(@month).latest_first.includes(:category)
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
  end
end
