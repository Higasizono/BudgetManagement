import { ref, watch, type Ref } from 'vue'
import { fetchBudget } from '@/api/budgets'
import { fetchEntries } from '@/api/entries'
import { fetchMonthlyTrend } from '@/api/monthlyTrends'
import { fetchSummary } from '@/api/summaries'
import type { Entry } from '@/types/entry'
import type { MonthlyBalance } from '@/types/monthlyTrend'
import type { Summary } from '@/types/summary'
import { toMonthKey, type YearMonth } from '@/utils/format'

/**
 * 表示中の月の明細一覧・集計・予算・直近 6 か月の収支。月が変わるたびに取得し直す。
 * 互いに食い違わないよう、すべてそろったときだけ画面に反映し、どれかが失敗したらすべて消す
 */
export function useMonthlyEntries(month: Ref<YearMonth>) {
  const entries = ref<Entry[]>([])
  const summary = ref<Summary | null>(null)
  /** 予算（円）。未設定なら null */
  const budget = ref<number | null>(null)
  /** 直近 6 か月の収支（古い順） */
  const trend = ref<MonthlyBalance[]>([])
  const loading = ref(false)
  const loadFailed = ref(false)

  // 月を素早く切り替えたとき、古い月のレスポンスが後から届いても表示しないための番号
  let latestRequest = 0

  async function load() {
    const request = ++latestRequest
    loadFailed.value = false
    try {
      const key = toMonthKey(month.value)
      const [newEntries, newSummary, newBudget, newTrend] = await Promise.all([
        fetchEntries(key),
        fetchSummary(key),
        fetchBudget(key),
        fetchMonthlyTrend(key),
      ])
      if (request !== latestRequest) return
      entries.value = newEntries
      summary.value = newSummary
      budget.value = newBudget.amount
      trend.value = newTrend
    } catch (error) {
      if (request !== latestRequest) return
      console.error(error)
      entries.value = []
      summary.value = null
      budget.value = null
      trend.value = []
      loadFailed.value = true
    } finally {
      if (request === latestRequest) loading.value = false
    }
  }

  watch(
    month,
    () => {
      loading.value = true
      load()
    },
    { immediate: true },
  )

  /** 保存・削除のあとに取得し直す。取得中も今の内容を表示したままにする */
  return { entries, summary, budget, trend, loading, loadFailed, reload: load }
}
