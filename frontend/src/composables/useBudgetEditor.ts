import { ref, watch, type Ref } from 'vue'
import { saveBudget } from '@/api/budgets'
import { ValidationError } from '@/api/client'
import { toMonthKey, type YearMonth } from '@/utils/format'

const SAVE_ERROR = '予算の保存に失敗しました'

/** 予算の入力と保存。reload は、保存に成功したあとに表示中の月のデータを取得し直す処理 */
export function useBudgetEditor(month: Ref<YearMonth>, reload: () => Promise<void>) {
  const editing = ref(false)
  const saving = ref(false)
  const saveError = ref('')

  function startEditing() {
    saveError.value = ''
    editing.value = true
  }

  function cancelEditing() {
    editing.value = false
  }

  // 切り替え先の月に誤って保存しないよう、月が変わったら入力をやめる
  watch(month, cancelEditing)

  /** 保存できたら true を返す。失敗したときは、入力欄を開いたままにする */
  async function save(amount: number): Promise<boolean> {
    saving.value = true
    saveError.value = ''
    try {
      await saveBudget(toMonthKey(month.value), amount)
      // 古い予算が一瞬見えないよう、取得し直してから入力欄を閉じる
      await reload()
      editing.value = false
      return true
    } catch (error) {
      const message = error instanceof ValidationError ? error.errors.amount?.[0] : undefined
      if (!message) console.error(error)
      saveError.value = message ?? SAVE_ERROR
      return false
    } finally {
      saving.value = false
    }
  }

  return { editing, saving, saveError, startEditing, cancelEditing, save }
}
