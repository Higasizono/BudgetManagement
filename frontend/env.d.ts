/// <reference types="vite/client" />

interface ImportMetaEnv {
  /** バックエンド（Rails API）の URL。例: http://localhost:3000 */
  readonly VITE_API_BASE_URL: string
}

interface ImportMeta {
  readonly env: ImportMetaEnv
}
