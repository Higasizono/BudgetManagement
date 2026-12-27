import { nextTick, watch, type ShallowRef } from 'vue'

interface ModalDialogOptions {
  /** 親が持つ開閉状態 */
  isOpen: () => boolean
  /** 送信中か。送信中は Esc キーで閉じない */
  isSubmitting: () => boolean
  /** 表示する直前の処理（入力内容の初期化など） */
  beforeOpen?: () => void
  /** 表示した直後に、最初の項目へフォーカスを当てる */
  focusInitial: () => void
  /** 親に閉じてもらう */
  requestClose: () => void
}

/**
 * ネイティブの <dialog> の開閉を、親が持つ開閉状態にそろえる。
 * 返す関数は、<dialog> の cancel・close イベントに割り当てる。
 */
export function useModalDialog(
  dialog: Readonly<ShallowRef<HTMLDialogElement | null>>,
  options: ModalDialogOptions,
) {
  watch(options.isOpen, async (open) => {
    const el = dialog.value
    if (!el) return
    if (open) {
      options.beforeOpen?.()
      if (!el.open) el.showModal()
      await nextTick()
      options.focusInitial()
    } else if (el.open) {
      el.close()
    }
  })

  // Esc キー。ダイアログを直接閉じず、親に閉じてもらう
  function onCancel(event: Event) {
    event.preventDefault()
    if (!options.isSubmitting()) options.requestClose()
  }

  // Esc キーを続けて押すと、onCancel で止めてもブラウザが強制的に閉じることがある。
  // そのままでは親の開閉状態とずれて二度と開けなくなるため、送信中なら開き直し、それ以外は親にも閉じてもらう
  function onClose() {
    // close イベントは少し遅れて届く。閉じた直後に開き直していたら、前回の分なので何もしない
    if (!options.isOpen() || dialog.value?.open) return
    if (options.isSubmitting()) dialog.value?.showModal()
    else options.requestClose()
  }

  return { onCancel, onClose }
}
