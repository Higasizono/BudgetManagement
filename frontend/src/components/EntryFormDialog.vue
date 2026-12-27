<script setup lang="ts">
import { computed, nextTick, reactive, ref, useTemplateRef, watch } from 'vue'
import type { Category } from '@/types/category'
import type { Entry, EntryErrors, EntryField, EntryInput, EntryKind } from '@/types/entry'
import {
  hasRequiredValues,
  validateEntryField,
  validateEntryForm,
  type EntryForm,
} from '@/utils/entryValidation'

const props = defineProps<{
  /** ダイアログを開いているか */
  open: boolean
  /** 編集する明細。null なら登録モード */
  entry: Entry | null
  /** カテゴリ一覧（支出・収入の両方） */
  categories: Category[]
  /** 登録モードの日付の初期値（YYYY-MM-DD） */
  defaultDate: string
  /** 送信中か（「登録」「保存」ボタンを非活性にする） */
  submitting: boolean
  /** サーバーが 422 で返したフィールドごとのエラー */
  serverErrors: EntryErrors
  /** API 呼び出しのエラー（ボタンの上に表示する） */
  apiError: string
}>()

const emit = defineEmits<{
  submit: [input: EntryInput]
  cancel: []
}>()

const dialog = useTemplateRef<HTMLDialogElement>('dialog')
const form = reactive<EntryForm>({
  occurred_on: '',
  kind: 'expense',
  category_id: '',
  amount: '',
  memo: '',
})
const errors = ref<EntryErrors>({})

const kindOptions: { value: EntryKind; label: string }[] = [
  { value: 'expense', label: '支出' },
  { value: 'income', label: '収入' },
]
const categoryOptions = computed(() => props.categories.filter((c) => c.kind === form.kind))
const canSubmit = computed(() => hasRequiredValues(form) && !props.submitting)

const title = computed(() => (props.entry ? '明細を編集' : '明細を追加'))
const submitLabel = computed(() => {
  const label = props.entry ? '保存' : '登録'
  return props.submitting ? `${label}中...` : label
})

function initialForm(): EntryForm {
  const { entry } = props
  if (!entry) {
    return {
      occurred_on: props.defaultDate,
      kind: 'expense',
      category_id: '',
      amount: '',
      memo: '',
    }
  }
  return {
    occurred_on: entry.occurred_on,
    kind: entry.kind,
    category_id: String(entry.category_id),
    amount: String(entry.amount),
    memo: entry.memo ?? '',
  }
}

function resetForm() {
  Object.assign(form, initialForm())
  errors.value = {}
}

watch(
  () => props.open,
  async (open) => {
    const el = dialog.value
    if (!el) return
    if (open) {
      resetForm()
      if (!el.open) el.showModal()
      await nextTick()
      focusField('occurred_on')
    } else if (el.open) {
      el.close()
    }
  },
)

// サーバーのエラーを、該当する入力欄の直下に表示する
watch(
  () => props.serverErrors,
  (serverErrors) => {
    errors.value = { ...errors.value, ...serverErrors }
  },
)

// 収支区分を切り替えたら、選んでいたカテゴリを未選択に戻す。
// form.kind を watch すると、編集モードで明細の内容を入れたときにもカテゴリが消えるため、ユーザーの操作だけで動かす
function onKindChange() {
  form.category_id = ''
}

// 表示中のエラーは、その入力欄が有効な値に直った時点で消す
watch(form, () => {
  for (const field of Object.keys(errors.value) as EntryField[]) {
    if (!validateEntryField(field, form)) {
      const next = { ...errors.value }
      delete next[field]
      errors.value = next
    }
  }
})

// 金額は数字だけを受け付ける（全角数字は半角に直す）
function onAmountInput(event: Event) {
  const input = event.target as HTMLInputElement
  const digits = input.value
    .replace(/[０-９]/g, (c) => String.fromCharCode(c.charCodeAt(0) - 0xfee0))
    .replace(/\D/g, '')
  form.amount = digits
  input.value = digits
}

function focusField(field: EntryField) {
  const el = dialog.value?.querySelector<HTMLElement>(`[data-field="${field}"]`)
  el?.focus()
}

function onSubmit() {
  if (!canSubmit.value) return
  const found = validateEntryForm(form)
  errors.value = found
  const firstInvalid = (Object.keys(found) as EntryField[])[0]
  if (firstInvalid) {
    focusField(firstInvalid)
    return
  }
  emit('submit', {
    occurred_on: form.occurred_on,
    kind: form.kind as EntryKind,
    category_id: Number(form.category_id),
    amount: Number(form.amount),
    memo: form.memo,
  })
}

// Esc キー。ダイアログを直接閉じず、親に閉じてもらう（開閉状態を props にそろえる）
function onCancel(event: Event) {
  event.preventDefault()
  if (!props.submitting) emit('cancel')
}

const errorId = (field: EntryField) => `entry-${field}-error`
</script>

<template>
  <dialog
    ref="dialog"
    class="m-auto w-[480px] rounded-lg p-0 shadow-xl backdrop:bg-slate-900/40"
    aria-labelledby="entry-dialog-title"
    @cancel="onCancel"
  >
    <form class="space-y-4 p-6" novalidate @submit.prevent="onSubmit">
      <h2 id="entry-dialog-title" class="text-lg font-bold">{{ title }}</h2>

      <div>
        <label for="entry-occurred-on" class="mb-1 block text-sm font-bold">
          日付 <span class="ml-1 rounded bg-red-100 px-1 text-xs text-red-700">必須</span>
        </label>
        <input
          id="entry-occurred-on"
          v-model="form.occurred_on"
          data-field="occurred_on"
          type="date"
          min="2000-01-01"
          max="2099-12-31"
          class="w-full rounded border border-slate-300 px-3 py-2 aria-invalid:border-red-600"
          :aria-invalid="errors.occurred_on ? 'true' : undefined"
          :aria-describedby="errors.occurred_on ? errorId('occurred_on') : undefined"
        />
        <p v-if="errors.occurred_on" :id="errorId('occurred_on')" class="mt-1 text-sm text-red-700">
          {{ errors.occurred_on }}
        </p>
      </div>

      <fieldset>
        <legend class="mb-1 text-sm font-bold">
          収支区分 <span class="ml-1 rounded bg-red-100 px-1 text-xs text-red-700">必須</span>
        </legend>
        <div class="flex gap-6" :aria-describedby="errors.kind ? errorId('kind') : undefined">
          <label
            v-for="(option, index) in kindOptions"
            :key="option.value"
            class="flex items-center gap-2"
          >
            <input
              v-model="form.kind"
              :data-field="index === 0 ? 'kind' : undefined"
              type="radio"
              name="entry-kind"
              :value="option.value"
              @change="onKindChange"
            />
            {{ option.label }}
          </label>
        </div>
        <p v-if="errors.kind" :id="errorId('kind')" class="mt-1 text-sm text-red-700">
          {{ errors.kind }}
        </p>
      </fieldset>

      <div>
        <label for="entry-category" class="mb-1 block text-sm font-bold">
          カテゴリ <span class="ml-1 rounded bg-red-100 px-1 text-xs text-red-700">必須</span>
        </label>
        <select
          id="entry-category"
          v-model="form.category_id"
          data-field="category_id"
          class="w-full rounded border border-slate-300 px-3 py-2 aria-invalid:border-red-600"
          :aria-invalid="errors.category_id ? 'true' : undefined"
          :aria-describedby="errors.category_id ? errorId('category_id') : undefined"
        >
          <option value="">選択してください</option>
          <option
            v-for="category in categoryOptions"
            :key="category.id"
            :value="String(category.id)"
          >
            {{ category.name }}
          </option>
        </select>
        <p v-if="errors.category_id" :id="errorId('category_id')" class="mt-1 text-sm text-red-700">
          {{ errors.category_id }}
        </p>
      </div>

      <div>
        <label for="entry-amount" class="mb-1 block text-sm font-bold">
          金額 <span class="ml-1 rounded bg-red-100 px-1 text-xs text-red-700">必須</span>
        </label>
        <div class="flex items-center gap-2">
          <input
            id="entry-amount"
            :value="form.amount"
            data-field="amount"
            type="text"
            inputmode="numeric"
            autocomplete="off"
            maxlength="7"
            class="w-full rounded border border-slate-300 px-3 py-2 text-right tabular-nums aria-invalid:border-red-600"
            :aria-invalid="errors.amount ? 'true' : undefined"
            :aria-describedby="errors.amount ? errorId('amount') : undefined"
            @input="onAmountInput"
          />
          <span>円</span>
        </div>
        <p v-if="errors.amount" :id="errorId('amount')" class="mt-1 text-sm text-red-700">
          {{ errors.amount }}
        </p>
      </div>

      <div>
        <label for="entry-memo" class="mb-1 block text-sm font-bold">メモ</label>
        <input
          id="entry-memo"
          v-model="form.memo"
          data-field="memo"
          type="text"
          class="w-full rounded border border-slate-300 px-3 py-2 aria-invalid:border-red-600"
          :aria-invalid="errors.memo ? 'true' : undefined"
          :aria-describedby="errors.memo ? errorId('memo') : undefined"
        />
        <p v-if="errors.memo" :id="errorId('memo')" class="mt-1 text-sm text-red-700">
          {{ errors.memo }}
        </p>
      </div>

      <p
        v-if="apiError"
        role="alert"
        class="rounded border border-red-300 bg-red-50 px-3 py-2 text-sm text-red-700"
      >
        {{ apiError }}
      </p>

      <div class="flex justify-end gap-3 pt-2">
        <button
          type="button"
          class="rounded border border-slate-300 px-4 py-2 hover:bg-slate-100 disabled:opacity-50"
          :disabled="submitting"
          @click="emit('cancel')"
        >
          キャンセル
        </button>
        <button
          type="submit"
          class="rounded bg-blue-700 px-4 py-2 font-bold text-white hover:bg-blue-800 disabled:cursor-not-allowed disabled:bg-slate-400"
          :disabled="!canSubmit"
        >
          {{ submitLabel }}
        </button>
      </div>
    </form>
  </dialog>
</template>
