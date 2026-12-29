<script setup lang="ts">
import { computed, nextTick, onMounted, ref, useTemplateRef } from 'vue'
import { fetchCategories } from '@/api/categories'
import { deleteBudget } from '@/api/budgets'
import { ApiError, ValidationError } from '@/api/client'
import { createEntry, deleteEntry, updateEntry } from '@/api/entries'
import BudgetPanel from '@/components/BudgetPanel.vue'
import CategorySummary from '@/components/CategorySummary.vue'
import ConfirmDialog from '@/components/ConfirmDialog.vue'
import EntryFormDialog from '@/components/EntryFormDialog.vue'
import EntryList from '@/components/EntryList.vue'
import MonthlySummary from '@/components/MonthlySummary.vue'
import MonthlyTrend from '@/components/MonthlyTrend.vue'
import MonthSwitcher from '@/components/MonthSwitcher.vue'
import { useBudgetEditor } from '@/composables/useBudgetEditor'
import { useMonthlyEntries } from '@/composables/useMonthlyEntries'
import { useSuccessMessage } from '@/composables/useSuccessMessage'
import type { Category } from '@/types/category'
import type { Entry, EntryErrors, EntryField, EntryInput } from '@/types/entry'
import {
  currentMonth,
  defaultEntryDate,
  formatDate,
  formatMonthHeading,
  formatYen,
  shiftMonth,
  toMonthKey,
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
const BUDGET_SAVED_MESSAGE = '予算を保存しました'
const BUDGET_DELETED_MESSAGE = '予算を削除しました'

const month = ref<YearMonth>(currentMonth())
const { entries, summary, budget, trend, loading, loadFailed, reload } = useMonthlyEntries(month)
const budgetPanel = useTemplateRef('budgetPanel')
const budgetEditor = useBudgetEditor(month, reload)
const {
  editing: budgetEditing,
  saving: budgetSaving,
  serverError: budgetServerError,
  apiError: budgetApiError,
} = budgetEditor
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

// 削除確認ダイアログの状態（明細と予算で共用）
type DeleteTarget = { type: 'entry'; entry: Entry } | { type: 'budget'; month: YearMonth }
const deleteDialogOpen = ref(false)
const deleteTarget = ref<DeleteTarget | null>(null)
const deleting = ref(false)
const deleteError = ref('')
const deleteTitle = computed(() =>
  deleteTarget.value?.type === 'budget' ? '予算を削除しますか？' : '明細を削除しますか？',
)
const deleteMessage = computed(() => {
  const target = deleteTarget.value
  if (!target) return ''
  if (target.type === 'budget') {
    return `${formatMonthHeading(target.month)}の予算を削除し、未設定に戻します。`
  }
  const { occurred_on, category_name, amount } = target.entry
  return `${formatDate(occurred_on)} ${category_name} ${formatYen(amount)} を削除します。`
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

function openDeleteDialog(target: DeleteTarget) {
  dialogOpener = document.activeElement instanceof HTMLElement ? document.activeElement : null
  deleteTarget.value = target
  deleteError.value = ''
  deleteDialogOpen.value = true
}

async function closeDeleteDialog() {
  deleteDialogOpen.value = false
  await nextTick()
  restoreFocus()
}

async function confirmDelete() {
  const target = deleteTarget.value
  if (!target) return
  deleting.value = true
  deleteError.value = ''
  try {
    if (target.type === 'budget') await deleteBudget(toMonthKey(target.month))
    else await deleteEntry(target.entry.id)
    // 明細の「削除」ボタンは行ごとなくなるため、フォーカスは「＋ 明細を追加」に移す
    if (target.type === 'entry') dialogOpener = null
    await closeDeleteDialog()
    showSuccess(target.type === 'budget' ? BUDGET_DELETED_MESSAGE : DELETED_MESSAGE)
    await reload()
    await nextTick()
    // 「予算を削除」ボタンは未設定になるとなくなるため、「予算を設定」に移す
    if (target.type === 'budget') budgetPanel.value?.focusEditButton()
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

async function submitBudget(amount: number) {
  if (!(await budgetEditor.save(amount))) return
  showSuccess(BUDGET_SAVED_MESSAGE)
  await nextTick()
  budgetPanel.value?.focusEditButton()
}

function changeMonth(months: number) {
  // 予算の保存中に切り替えると、保存の結果を表示する場所がなくなるため、終わるまで待ってもらう
  if (budgetSaving.value) return
  month.value = shiftMonth(month.value, months)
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

      <MonthSwitcher :month="month" @prev="changeMonth(-1)" @next="changeMonth(1)" />

      <MonthlySummary v-if="!loadFailed" :summary="summary" :loading="loading" />

      <BudgetPanel
        v-if="!loadFailed"
        ref="budgetPanel"
        :budget="budget"
        :expense="summary?.expense ?? 0"
        :loading="loading"
        :editing="budgetEditing"
        :saving="budgetSaving"
        :server-error="budgetServerError"
        :api-error="budgetApiError"
        @edit="budgetEditor.startEditing"
        @cancel="budgetEditor.cancelEditing"
        @save="submitBudget"
        @delete="openDeleteDialog({ type: 'budget', month })"
      />

      <EntryList
        v-if="!loadFailed"
        ref="entryList"
        :entries="entries"
        :loading="loading"
        @add="openDialog(null)"
        @edit="openDialog"
        @delete="(entry) => openDeleteDialog({ type: 'entry', entry })"
      />

      <CategorySummary
        v-if="!loadFailed"
        :expenses="summary?.expenses_by_category ?? []"
        :loading="loading"
      />

      <MonthlyTrend v-if="!loadFailed" :months="trend" :loading="loading" />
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
      :title="deleteTitle"
      :message="deleteMessage"
      :submitting="deleting"
      :api-error="deleteError"
      @confirm="confirmDelete"
      @cancel="closeDeleteDialog"
    />
  </div>
</template>
