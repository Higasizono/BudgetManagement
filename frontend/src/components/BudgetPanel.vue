<script setup lang="ts">
import { computed, nextTick, ref, useTemplateRef, watch } from 'vue'
import { isValidAmount, normalizeAmountInput } from '@/utils/amount'
import { formatYen } from '@/utils/format'

const props = defineProps<{
  /** 表示中の月の予算。未設定なら null */
  budget: number | null
  /** 表示中の月の支出合計 */
  expense: number
  /** 取得中か */
  loading: boolean
  /** 金額を入力中か */
  editing: boolean
  /** 保存中か */
  saving: boolean
  /** 保存に失敗したときのエラー */
  saveError: string
}>()

const emit = defineEmits<{
  edit: []
  cancel: []
  save: [amount: number]
  delete: []
}>()

const AMOUNT_ERROR = '予算は 1〜9,999,999 円の整数で入力してください'

const amount = ref('')
const amountError = ref('')
const errorMessage = computed(() => amountError.value || props.saveError)

const remaining = computed(() => (props.budget ?? 0) - props.expense)
const isOver = computed(() => remaining.value < 0)
/** 消化率（%）。小数点以下は切り捨て */
const usageRate = computed(() =>
  props.budget ? Math.floor((props.expense * 100) / props.budget) : 0,
)
const barWidth = computed(() => `${Math.min(usageRate.value, 100)}%`)

const amountInput = useTemplateRef<HTMLInputElement>('amountInput')
const editButton = useTemplateRef<HTMLButtonElement>('editButton')
const focusEditButton = () => editButton.value?.focus()
defineExpose({
  /** 「予算を設定」「予算を変更」ボタンにフォーカスを当てる */
  focusEditButton,
})

watch(
  () => props.editing,
  async (editing) => {
    if (!editing) return
    amount.value = props.budget === null ? '' : String(props.budget)
    amountError.value = ''
    await nextTick()
    amountInput.value?.focus()
  },
)

// 保存に失敗したら、すぐ直せるよう入力欄にフォーカスを戻す（送信中はボタンが非活性になり、フォーカスを失うため）
watch(
  () => props.saving,
  (saving) => {
    if (!saving && props.editing) amountInput.value?.focus()
  },
)

// maxlength は付けない。カンマを取り除く前に切られ、貼り付けた「1,200,000」が別の金額になるため
function onInput(event: Event) {
  const input = event.target as HTMLInputElement
  amount.value = normalizeAmountInput(input.value)
  input.value = amount.value
  if (isValidAmount(amount.value)) amountError.value = ''
}

function onSubmit() {
  if (amount.value === '' || props.saving) return
  if (!isValidAmount(amount.value)) {
    amountError.value = AMOUNT_ERROR
    amountInput.value?.focus()
    return
  }
  emit('save', Number(amount.value))
}

async function onCancel() {
  if (props.saving) return
  emit('cancel')
  await nextTick()
  focusEditButton()
}

function onEsc(event: KeyboardEvent) {
  // 日本語入力の変換を取り消す Esc では閉じない
  if (!event.isComposing) onCancel()
}
</script>

<template>
  <!-- 取得中と表示中で高さをそろえ、下の明細一覧が大きく動かないようにする -->
  <section aria-label="予算" class="min-h-32 rounded border border-slate-300 p-4">
    <p v-if="loading" class="py-9 text-center text-slate-600">読み込み中...</p>

    <form v-else-if="editing" novalidate @submit.prevent="onSubmit" @keydown.esc="onEsc">
      <div class="flex items-center gap-2">
        <label for="budget-amount" class="mr-2 font-bold">予算</label>
        <input
          id="budget-amount"
          ref="amountInput"
          :value="amount"
          type="text"
          inputmode="numeric"
          autocomplete="off"
          class="w-40 rounded border border-slate-300 px-3 py-2 text-right tabular-nums aria-invalid:border-red-600"
          :readonly="saving"
          :aria-invalid="amountError ? 'true' : undefined"
          :aria-describedby="errorMessage ? 'budget-amount-error' : undefined"
          @input="onInput"
        />
        <span class="mr-4">円</span>
        <button
          type="submit"
          class="rounded bg-blue-700 px-4 py-2 font-bold text-white hover:bg-blue-800 disabled:cursor-not-allowed disabled:bg-slate-400"
          :disabled="amount === '' || saving"
        >
          {{ saving ? '保存中...' : '保存' }}
        </button>
        <button
          type="button"
          class="rounded border border-slate-300 px-4 py-2 hover:bg-slate-100 disabled:opacity-50"
          :disabled="saving"
          @click="onCancel"
        >
          キャンセル
        </button>
      </div>
      <p
        v-if="errorMessage"
        id="budget-amount-error"
        role="alert"
        class="mt-2 text-sm text-red-700"
      >
        {{ errorMessage }}
      </p>
    </form>

    <template v-else>
      <p v-if="budget === null" class="text-slate-600">予算は未設定です</p>
      <template v-else>
        <dl class="flex flex-wrap gap-x-8 gap-y-2">
          <div class="flex items-baseline gap-2">
            <dt class="text-sm font-bold text-slate-600">予算</dt>
            <dd class="text-lg font-bold tabular-nums">{{ formatYen(budget) }}</dd>
          </div>
          <div class="flex items-baseline gap-2">
            <dt class="text-sm font-bold text-slate-600">支出</dt>
            <dd class="text-lg font-bold text-red-700 tabular-nums">{{ formatYen(expense) }}</dd>
          </div>
          <!-- 超過のときは「160円 超過」の順に見せる -->
          <div class="flex items-baseline gap-2" :class="{ 'flex-row-reverse': isOver }">
            <dt class="text-sm font-bold text-slate-600">{{ isOver ? '超過' : '残り' }}</dt>
            <dd class="text-lg font-bold tabular-nums" :class="{ 'text-red-700': isOver }">
              {{ formatYen(Math.abs(remaining)) }}
            </dd>
          </div>
          <div class="flex items-baseline gap-2">
            <dt class="text-sm font-bold text-slate-600">消化率</dt>
            <dd class="text-lg font-bold tabular-nums">{{ usageRate }}%</dd>
          </div>
        </dl>
        <!-- 同じ数値を上に文字で表示しているため、横棒は読み上げない -->
        <div class="mt-3 h-3 overflow-hidden rounded bg-slate-200" aria-hidden="true">
          <div
            class="h-full"
            :class="isOver ? 'bg-red-600' : 'bg-blue-600'"
            :style="{ width: barWidth }"
          ></div>
        </div>
      </template>

      <div class="mt-3 flex justify-end gap-2">
        <button
          ref="editButton"
          type="button"
          class="rounded border border-slate-300 px-3 py-1 hover:bg-slate-100 focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-blue-600"
          @click="emit('edit')"
        >
          {{ budget === null ? '予算を設定' : '予算を変更' }}
        </button>
        <button
          v-if="budget !== null"
          type="button"
          class="rounded border border-red-300 px-3 py-1 text-red-700 hover:bg-red-50 focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-blue-600"
          @click="emit('delete')"
        >
          予算を削除
        </button>
      </div>
    </template>
  </section>
</template>
