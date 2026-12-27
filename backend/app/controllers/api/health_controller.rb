module Api
  # API が起動しているか、DB に接続できるかを確認するためのエンドポイント。
  class HealthController < ApplicationController
    def show
      if database_available?
        render json: { status: "ok", database: "ok" }
      else
        render json: { status: "error", database: "error" }, status: :service_unavailable
      end
    end

    private

    def database_available?
      ActiveRecord::Base.with_connection { |connection| connection.select_value("SELECT 1") }
      true
    rescue ActiveRecord::ActiveRecordError => e
      # 接続先などの詳細はレスポンスに含めず、ログにだけ残す。
      Rails.logger.error("[health] DB に接続できません: #{e.class}: #{e.message}")
      false
    end
  end
end
