module Api
  # 月ごとの支出予算。予算は 1 か月に 1 つのため、id ではなく month で指定する。
  class BudgetsController < ApplicationController
    include MonthParam

    before_action :set_month

    # GET /api/budget?month=YYYY-MM
    # 未設定の月は amount が null になる
    def show
      render json: { amount: Budget.find_by(target_month: @month)&.amount }
    end

    # PUT /api/budget?month=YYYY-MM
    # 本文: { "budget": { "amount" } }。設定済みの月は上書きする
    def update
      budget = Budget.find_or_initialize_by(target_month: @month)
      if budget.update(budget_params)
        render json: { amount: budget.amount }
      else
        render json: { errors: budget.errors.to_hash }, status: :unprocessable_content
      end
    end

    # DELETE /api/budget?month=YYYY-MM
    # すでに未設定でも、結果は同じなので 204 を返す
    def destroy
      Budget.find_by(target_month: @month)&.destroy!
      head :no_content
    end

    private

    def budget_params
      params.expect(budget: [ :amount ])
    end
  end
end
