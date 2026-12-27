module Api
  class CategoriesController < ApplicationController
    # GET /api/categories
    def index
      categories = Category.ordered
      render json: categories.map { |category| category.slice(:id, :kind, :name, :position) }
    end
  end
end
