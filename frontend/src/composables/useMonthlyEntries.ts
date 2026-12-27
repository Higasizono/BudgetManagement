import { ref, watch, type Ref } from 'vue'
import { fetchEntries } from '@/api/entries'
import type { Entry } from '@/types/entry'
import { toMonthKey, type YearMonth } from '@/utils/format'

/** 表示中の月の明細一覧。月が変わるたびに取得し直す */
export function useMonthlyEntries(month: Ref<YearMonth>) {
  const entries = ref<Entry[]>([])
  const loading = ref(false)
  const loadFailed = ref(false)

  // 月を素早く切り替えたとき、古い月のレスポンスが後から届いても表示しないための番号
  let latestRequest = 0

  async function load() {
    const request = ++latestRequest
    loadFailed.value = false
    try {
      const result = await fetchEntries(toMonthKey(month.value))
      if (request !== latestRequest) return
      entries.value = result
    } catch (error) {
      if (request !== latestRequest) return
      console.error(error)
      entries.value = []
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

  /** 保存・削除のあとに取得し直す。取得中も今の一覧を表示したままにする */
  return { entries, loading, loadFailed, reload: load }
}
