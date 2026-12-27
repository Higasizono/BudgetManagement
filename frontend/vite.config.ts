import { fileURLToPath, URL } from 'node:url'

import { defineConfig } from 'vite'
import vue from '@vitejs/plugin-vue'
import tailwindcss from '@tailwindcss/vite'
import vueDevTools from 'vite-plugin-vue-devtools'

// https://vite.dev/config/
export default defineConfig({
  plugins: [vue(), tailwindcss(), vueDevTools()],
  resolve: {
    alias: {
      '@': fileURLToPath(new URL('./src', import.meta.url)),
    },
  },
  server: {
    // バックエンドの CORS 設定（http://localhost:5173 のみ許可）と結びついているため、5173 番で固定する。
    // 使用中のときは別のポートに逃げず、エラーで止まる。
    port: 5173,
    strictPort: true,
  },
})
