<script setup lang="ts">
import { ref, watch } from 'vue'
import { fetchEntries } from '@/api/entries'
import EntryList from '@/components/EntryList.vue'
import MonthSwitcher from '@/components/MonthSwitcher.vue'
import type { Entry } from '@/types/entry'
import { currentMonth, shiftMonth, toMonthKey, type YearMonth } from '@/utils/format'

const month = ref<YearMonth>(currentMonth())
const entries = ref<Entry[]>([])
const loading = ref(false)
const errorMessage = ref('')

// 月を素早く切り替えたとき、古い月のレスポンスが後から届いても表示しないための番号
let latestRequest = 0

async function load(target: YearMonth) {
  const request = ++latestRequest
  loading.value = true
  errorMessage.value = ''
  try {
    const result = await fetchEntries(toMonthKey(target))
    if (request !== latestRequest) return
    entries.value = result
  } catch (error) {
    if (request !== latestRequest) return
    console.error(error)
    entries.value = []
    errorMessage.value = 'データの取得に失敗しました'
  } finally {
    if (request === latestRequest) loading.value = false
  }
}

watch(month, (target) => load(target), { immediate: true })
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

      <p v-if="loading" class="py-6 text-center text-slate-600">読み込み中...</p>
      <EntryList v-else-if="!errorMessage" :entries="entries" />
    </main>
  </div>
</template>
