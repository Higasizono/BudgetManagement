<script setup lang="ts">
import { computed, nextTick, onMounted, ref, watch } from 'vue'
import { fetchCategories } from '@/api/categories'
import { ValidationError } from '@/api/client'
import { createEntry, fetchEntries } from '@/api/entries'
import EntryFormDialog from '@/components/EntryFormDialog.vue'
import EntryList from '@/components/EntryList.vue'
import MonthSwitcher from '@/components/MonthSwitcher.vue'
import type { Category } from '@/types/category'
import type { Entry, EntryErrors, EntryField, EntryInput } from '@/types/entry'
import { currentMonth, defaultEntryDate, shiftMonth, toMonthKey, type YearMonth } from '@/utils/format'

const LOAD_ERROR = 'データの取得に失敗しました'
const CREATE_ERROR = '明細の登録に失敗しました'

const month = ref<YearMonth>(currentMonth())
const entries = ref<Entry[]>([])
const categories = ref<Category[]>([])
const loading = ref(false)
const loadError = ref('')
const categoriesError = ref('')
const errorMessage = computed(() => loadError.value || categoriesError.value)

// 明細入力ダイアログの状態
const dialogOpen = ref(false)
const dialogDefaultDate = ref('')
const submitting = ref(false)
const serverErrors = ref<EntryErrors>({})
const apiError = ref('')
let dialogOpener: HTMLElement | null = null

// 月を素早く切り替えたとき、古い月のレスポンスが後から届いても表示しないための番号
let latestRequest = 0

async function load(target: YearMonth) {
  const request = ++latestRequest
  loading.value = true
  loadError.value = ''
  try {
    const result = await fetchEntries(toMonthKey(target))
    if (request !== latestRequest) return
    entries.value = result
  } catch (error) {
    if (request !== latestRequest) return
    console.error(error)
    entries.value = []
    loadError.value = LOAD_ERROR
  } finally {
    if (request === latestRequest) loading.value = false
  }
}

async function loadCategories() {
  try {
    categories.value = await fetchCategories()
    categoriesError.value = ''
  } catch (error) {
    console.error(error)
    categoriesError.value = LOAD_ERROR
  }
}

watch(month, (target) => load(target), { immediate: true })
onMounted(loadCategories)

async function openCreateDialog() {
  dialogOpener = document.activeElement instanceof HTMLElement ? document.activeElement : null
  if (categories.value.length === 0) await loadCategories()
  dialogDefaultDate.value = defaultEntryDate(month.value)
  serverErrors.value = {}
  apiError.value = ''
  dialogOpen.value = true
}

async function closeDialog() {
  dialogOpen.value = false
  await nextTick()
  // フォーカスを、ダイアログを開いたボタンに戻す（なければ「＋ 明細を追加」）
  const fallback = document.querySelector<HTMLElement>('[data-testid="add-entry"]')
  ;(dialogOpener?.isConnected ? dialogOpener : fallback)?.focus()
}

async function submitEntry(input: EntryInput) {
  submitting.value = true
  apiError.value = ''
  try {
    await createEntry(input)
    await closeDialog()
    // 表示月は変えずに取り直す（別の月の日付で登録した明細は一覧に出ない）
    await load(month.value)
  } catch (error) {
    if (error instanceof ValidationError) {
      const fields: EntryErrors = {}
      for (const [field, messages] of Object.entries(error.errors)) {
        if (messages[0]) fields[field as EntryField] = messages[0]
      }
      serverErrors.value = fields
    } else {
      console.error(error)
      apiError.value = CREATE_ERROR
    }
  } finally {
    submitting.value = false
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

    <main class="mx-auto max-w-[1024px] space-y-8 px-6 py-6">
      <p v-if="errorMessage" role="alert" class="rounded border border-red-300 bg-red-50 px-4 py-3 text-red-700">
        {{ errorMessage }}
      </p>

      <MonthSwitcher :month="month" @prev="month = shiftMonth(month, -1)" @next="month = shiftMonth(month, 1)" />

      <EntryList v-if="!loadError" :entries="entries" :loading="loading" @add="openCreateDialog" />
    </main>

    <EntryFormDialog
      :open="dialogOpen"
      :categories="categories"
      :default-date="dialogDefaultDate"
      :submitting="submitting"
      :server-errors="serverErrors"
      :api-error="apiError"
      @submit="submitEntry"
      @cancel="closeDialog"
    />
  </div>
</template>
