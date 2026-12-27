module Api
  # API が起動しているかを確認するためのエンドポイント。DB には接続しない。
  class HealthController < ApplicationController
    def show
      render json: { status: "ok" }
    end
  end
end
