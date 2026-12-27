/// <reference types="vite/client" />

interface ImportMetaEnv {
  /** バックエンド（Rails API）の URL。例: http://localhost:3000。未設定なら画面と同じオリジンを使う */
  readonly VITE_API_BASE_URL?: string
}

interface ImportMeta {
  readonly env: ImportMetaEnv
}
