<script setup lang="ts">
import { nextTick, useTemplateRef, watch } from 'vue'

const props = defineProps<{
  /** ダイアログを開いているか */
  open: boolean
  /** 見出し */
  title: string
  /** 本文 */
  message: string
  /** 送信中か（ボタンを非活性にする） */
  submitting: boolean
  /** API 呼び出しのエラー（ボタンの上に表示する） */
  apiError: string
}>()

const emit = defineEmits<{
  confirm: []
  cancel: []
}>()

const dialog = useTemplateRef<HTMLDialogElement>('dialog')
const cancelButton = useTemplateRef<HTMLButtonElement>('cancelButton')

watch(
  () => props.open,
  async (open) => {
    const el = dialog.value
    if (!el) return
    if (open) {
      if (!el.open) el.showModal()
      await nextTick()
      // Enter キーの押し間違いで削除しないよう、「キャンセル」にフォーカスを当てる
      cancelButton.value?.focus()
    } else if (el.open) {
      el.close()
    }
  },
)

// Esc キー。ダイアログを直接閉じず、親に閉じてもらう（開閉状態を props にそろえる）
function onCancel(event: Event) {
  event.preventDefault()
  if (!props.submitting) emit('cancel')
}
</script>

<template>
  <dialog
    ref="dialog"
    class="m-auto w-[400px] rounded-lg p-0 shadow-xl backdrop:bg-slate-900/40"
    aria-labelledby="confirm-dialog-title"
    aria-describedby="confirm-dialog-message"
    @cancel="onCancel"
  >
    <div class="space-y-4 p-6">
      <h2 id="confirm-dialog-title" class="text-lg font-bold">{{ title }}</h2>
      <p id="confirm-dialog-message">{{ message }}</p>

      <p
        v-if="apiError"
        role="alert"
        class="rounded border border-red-300 bg-red-50 px-3 py-2 text-sm text-red-700"
      >
        {{ apiError }}
      </p>

      <div class="flex justify-end gap-3 pt-2">
        <button
          ref="cancelButton"
          type="button"
          class="rounded border border-slate-300 px-4 py-2 hover:bg-slate-100 disabled:opacity-50"
          :disabled="submitting"
          @click="emit('cancel')"
        >
          キャンセル
        </button>
        <button
          type="button"
          class="rounded bg-red-700 px-4 py-2 font-bold text-white hover:bg-red-800 disabled:cursor-not-allowed disabled:bg-slate-400"
          :disabled="submitting"
          @click="emit('confirm')"
        >
          {{ submitting ? '削除中...' : '削除する' }}
        </button>
      </div>
    </div>
  </dialog>
</template>
