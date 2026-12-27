import { onBeforeUnmount, ref } from 'vue'

const DISPLAY_MS = 4000

/** 登録・更新・削除の完了メッセージ。数秒で自動的に消える */
export function useSuccessMessage() {
  const successMessage = ref('')
  let timer: ReturnType<typeof setTimeout> | undefined

  function showSuccess(message: string) {
    clearTimeout(timer)
    successMessage.value = message
    timer = setTimeout(() => (successMessage.value = ''), DISPLAY_MS)
  }
  onBeforeUnmount(() => clearTimeout(timer))

  return { successMessage, showSuccess }
}
