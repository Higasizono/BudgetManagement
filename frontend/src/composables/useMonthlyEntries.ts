import { ref, watch, type Ref } from 'vue'
import { fetchEntries } from '@/api/entries'
import { fetchSummary } from '@/api/summaries'
import type { Entry } from '@/types/entry'
import type { Summary } from '@/types/summary'
import { toMonthKey, type YearMonth } from '@/utils/format'

/**
 * 表示中の月の明細一覧と、その集計。月が変わるたびに取得し直す。
 * 一覧と合計が食い違わないよう、両方そろったときだけ画面に反映し、片方でも失敗したら両方を消す
 */
export function useMonthlyEntries(month: Ref<YearMonth>) {
  const entries = ref<Entry[]>([])
  const summary = ref<Summary | null>(null)
  const loading = ref(false)
  const loadFailed = ref(false)

  // 月を素早く切り替えたとき、古い月のレスポンスが後から届いても表示しないための番号
  let latestRequest = 0

  async function load() {
    const request = ++latestRequest
    loadFailed.value = false
    try {
      const key = toMonthKey(month.value)
      const [newEntries, newSummary] = await Promise.all([fetchEntries(key), fetchSummary(key)])
      if (request !== latestRequest) return
      entries.value = newEntries
      summary.value = newSummary
    } catch (error) {
      if (request !== latestRequest) return
      console.error(error)
      entries.value = []
      summary.value = null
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
  return { entries, summary, loading, loadFailed, reload: load }
}
