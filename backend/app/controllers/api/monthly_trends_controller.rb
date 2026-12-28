module Api
  class MonthlyTrendsController < ApplicationController
    include MonthParam

    before_action :set_month

    # GET /api/monthly_trend?month=YYYY-MM
    def show
      render json: MonthlyTrend.new(@month).rows
    end
  end
end
