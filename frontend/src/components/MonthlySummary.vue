<script setup lang="ts">
import { computed } from 'vue'
import type { Summary } from '@/types/summary'
import { formatYen } from '@/utils/format'

const props = defineProps<{
  /** 表示中の月の集計。まだ取得していないときは null */
  summary: Summary | null
  /** 取得中か */
  loading: boolean
}>()

const items = computed(() => {
  const { summary } = props
  if (!summary) return []
  return [
    { label: '収入', amount: summary.income, class: 'text-blue-700' },
    { label: '支出', amount: summary.expense, class: 'text-red-700' },
    {
      label: '収支',
      amount: summary.balance,
      class: summary.balance < 0 ? 'text-red-700' : 'text-slate-900',
    },
  ]
})
</script>

<template>
  <!-- 取得中と表示中で高さを変えず、下の明細一覧が動かないようにする -->
  <section aria-label="月次集計" class="min-h-24">
    <p v-if="loading" class="py-9 text-center text-slate-600">読み込み中...</p>
    <dl v-else class="grid grid-cols-3 gap-4">
      <div v-for="item in items" :key="item.label" class="rounded border border-slate-300 p-4">
        <dt class="text-sm font-bold text-slate-600">{{ item.label }}</dt>
        <dd class="mt-1 text-right text-2xl font-bold tabular-nums" :class="item.class">
          {{ formatYen(item.amount) }}
        </dd>
      </div>
    </dl>
  </section>
</template>
