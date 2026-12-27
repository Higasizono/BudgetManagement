<script setup lang="ts">
import { computed, nextTick, onMounted, ref, useTemplateRef } from 'vue'
import { fetchCategories } from '@/api/categories'
import { ApiError, ValidationError } from '@/api/client'
import { createEntry, deleteEntry, updateEntry } from '@/api/entries'
import ConfirmDialog from '@/components/ConfirmDialog.vue'
import EntryFormDialog from '@/components/EntryFormDialog.vue'
import EntryList from '@/components/EntryList.vue'
import MonthlySummary from '@/components/MonthlySummary.vue'
import MonthSwitcher from '@/components/MonthSwitcher.vue'
import { useMonthlyEntries } from '@/composables/useMonthlyEntries'
import { useSuccessMessage } from '@/composables/useSuccessMessage'
import type { Category } from '@/types/category'
import type { Entry, EntryErrors, EntryField, EntryInput } from '@/types/entry'
import {
  currentMonth,
  defaultEntryDate,
  formatDate,
  formatYen,
  shiftMonth,
  type YearMonth,
} from '@/utils/format'

const LOAD_ERROR = 'データの取得に失敗しました'
const CREATE_ERROR = '明細の登録に失敗しました'
const UPDATE_ERROR = '明細の保存に失敗しました'
const DELETE_ERROR = '削除に失敗しました。もう一度お試しください'
const NOT_FOUND_ERROR = '明細が見つかりません'
const CREATED_MESSAGE = '明細を登録しました'
const UPDATED_MESSAGE = '明細を更新しました'
const DELETED_MESSAGE = '明細を削除しました'

const month = ref<YearMonth>(currentMonth())
const { entries, summary, loading, loadFailed, reload } = useMonthlyEntries(month)
const { successMessage, showSuccess } = useSuccessMessage()
const categories = ref<Category[]>([])
const categoriesFailed = ref(false)
const errorMessage = computed(() => (loadFailed.value || categoriesFailed.value ? LOAD_ERROR : ''))

// 明細入力ダイアログの状態
const dialogOpen = ref(false)
/** 編集中の明細。null なら登録モード */
const editingEntry = ref<Entry | null>(null)
const dialogDefaultDate = ref('')
const submitting = ref(false)
const serverErrors = ref<EntryErrors>({})
const apiError = ref('')
const entryList = useTemplateRef('entryList')
let dialogOpener: HTMLElement | null = null

// 削除確認ダイアログの状態
const deleteDialogOpen = ref(false)
const deletingEntry = ref<Entry | null>(null)
const deleting = ref(false)
const deleteError = ref('')
const deleteMessage = computed(() => {
  const entry = deletingEntry.value
  if (!entry) return ''
  return `${formatDate(entry.occurred_on)} ${entry.category_name} ${formatYen(entry.amount)} を削除します。`
})

async function loadCategories() {
  try {
    categories.value = await fetchCategories()
    categoriesFailed.value = false
  } catch (error) {
    console.error(error)
    categoriesFailed.value = true
  }
}

onMounted(loadCategories)

async function openDialog(entry: Entry | null) {
  dialogOpener = document.activeElement instanceof HTMLElement ? document.activeElement : null
  if (categories.value.length === 0) await loadCategories()
  editingEntry.value = entry
  dialogDefaultDate.value = defaultEntryDate(month.value)
  serverErrors.value = {}
  apiError.value = ''
  dialogOpen.value = true
}

async function closeDialog() {
  dialogOpen.value = false
  await nextTick()
  restoreFocus()
}

/** フォーカスを、ダイアログを開いたボタンに戻す（なければ「＋ 明細を追加」） */
function restoreFocus() {
  if (dialogOpener?.isConnected) dialogOpener.focus()
  else entryList.value?.focusAddButton()
}

function isNotFound(error: unknown): boolean {
  return error instanceof ApiError && error.status === 404
}

async function submitEntry(input: EntryInput) {
  const target = editingEntry.value
  submitting.value = true
  apiError.value = ''
  try {
    if (target) await updateEntry(target.id, input)
    else await createEntry(input)
    await closeDialog()
    showSuccess(target ? UPDATED_MESSAGE : CREATED_MESSAGE)
    // 表示月は変えずに取り直す（別の月の日付で保存した明細は一覧に出ない）。
    // 一覧を消すと、フォーカスを戻した「編集」ボタンもなくなるため、表示したまま取り直す
    await reload()
    await nextTick()
    // 明細が別の月に移って「編集」ボタンがなくなったときは、フォーカスを移し直す
    if (document.activeElement === document.body) restoreFocus()
  } catch (error) {
    if (error instanceof ValidationError) {
      const fields: EntryErrors = {}
      for (const [field, messages] of Object.entries(error.errors)) {
        if (messages[0]) fields[field as EntryField] = messages[0]
      }
      serverErrors.value = fields
    } else {
      console.error(error)
      if (!target) apiError.value = CREATE_ERROR
      else if (isNotFound(error)) {
        apiError.value = NOT_FOUND_ERROR
        reload() // すでに無い明細の行を、背後の一覧から消す
      } else apiError.value = UPDATE_ERROR
    }
  } finally {
    submitting.value = false
  }
}

function openDeleteDialog(entry: Entry) {
  dialogOpener = document.activeElement instanceof HTMLElement ? document.activeElement : null
  deletingEntry.value = entry
  deleteError.value = ''
  deleteDialogOpen.value = true
}

async function closeDeleteDialog() {
  deleteDialogOpen.value = false
  await nextTick()
  restoreFocus()
}

async function confirmDelete() {
  const target = deletingEntry.value
  if (!target) return
  deleting.value = true
  deleteError.value = ''
  try {
    await deleteEntry(target.id)
    // 「削除」ボタンは行ごとなくなるため、フォーカスは「＋ 明細を追加」に移す
    dialogOpener = null
    await closeDeleteDialog()
    showSuccess(DELETED_MESSAGE)
    await reload()
  } catch (error) {
    console.error(error)
    if (isNotFound(error)) {
      deleteError.value = NOT_FOUND_ERROR
      reload() // すでに無い明細の行を、背後の一覧から消す
    } else {
      deleteError.value = DELETE_ERROR
    }
  } finally {
    deleting.value = false
  }
}
</script>

<template>
  <div class="min-h-screen bg-white text-slate-900">
    <header class="border-b border-slate-200">
      <div class="mx-auto max-w-[1024px] px-6 py-4">
        <p class="text-xl font-bold">家計簿</p>
      </div>
    </header>

    <!-- 読み上げソフトに伝わるよう、role="status" の要素は常に置いておき、中身だけを出し入れする -->
    <div role="status" class="pointer-events-none fixed inset-x-0 top-4 z-10 flex justify-center">
      <p
        v-if="successMessage"
        class="rounded border border-green-300 bg-green-50 px-4 py-3 font-bold text-green-800 shadow-lg"
      >
        {{ successMessage }}
      </p>
    </div>

    <main class="mx-auto max-w-[1024px] space-y-8 px-6 py-6">
      <p
        v-if="errorMessage"
        role="alert"
        class="rounded border border-red-300 bg-red-50 px-4 py-3 text-red-700"
      >
        {{ errorMessage }}
      </p>

      <MonthSwitcher
        :month="month"
        @prev="month = shiftMonth(month, -1)"
        @next="month = shiftMonth(month, 1)"
      />

      <MonthlySummary v-if="!loadFailed" :summary="summary" :loading="loading" />

      <EntryList
        v-if="!loadFailed"
        ref="entryList"
        :entries="entries"
        :loading="loading"
        @add="openDialog(null)"
        @edit="openDialog"
        @delete="openDeleteDialog"
      />
    </main>

    <EntryFormDialog
      :open="dialogOpen"
      :entry="editingEntry"
      :categories="categories"
      :default-date="dialogDefaultDate"
      :submitting="submitting"
      :server-errors="serverErrors"
      :api-error="apiError"
      @submit="submitEntry"
      @cancel="closeDialog"
    />

    <ConfirmDialog
      :open="deleteDialogOpen"
      title="明細を削除しますか？"
      :message="deleteMessage"
      :submitting="deleting"
      :api-error="deleteError"
      @confirm="confirmDelete"
      @cancel="closeDeleteDialog"
    />
  </div>
</template>
