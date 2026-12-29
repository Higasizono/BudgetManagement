import { createRouter, createWebHistory } from 'vue-router'
import TopPage from '@/pages/TopPage.vue'

const router = createRouter({
  history: createWebHistory(import.meta.env.BASE_URL),
  routes: [
    { path: '/', name: 'top', component: TopPage },
    // 存在しない URL は、白い画面にせずトップページに移動する
    { path: '/:pathMatch(.*)*', redirect: { name: 'top' } },
  ],
})

export default router
