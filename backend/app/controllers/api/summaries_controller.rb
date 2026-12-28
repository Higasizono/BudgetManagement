module Api
  class SummariesController < ApplicationController
    include MonthParam

    before_action :set_month

    # GET /api/summary?month=YYYY-MM
    def show
      summary = MonthlySummary.new(@month)
      render json: {
        income: summary.income,
        expense: summary.expense,
        balance: summary.balance,
        expenses_by_category: summary.expenses_by_category
      }
    end
  end
end
