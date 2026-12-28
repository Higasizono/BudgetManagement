<script setup lang="ts">
import MonthlyBarChart from '@/components/MonthlyBarChart.vue'
import type { MonthlyBalance } from '@/types/monthlyTrend'
import { formatMonthHeading, formatYen, parseMonthKey } from '@/utils/format'
import { EXPENSE_COLOR, INCOME_COLOR } from '@/utils/kindColors'

defineProps<{
  /** 直近 6 か月の収支（古い順） */
  months: MonthlyBalance[]
  /** 取得中か */
  loading: boolean
}>()

const legend = [
  { label: '収入', color: INCOME_COLOR },
  { label: '支出', color: EXPENSE_COLOR },
]
</script>

<template>
  <section aria-labelledby="monthly-trend-heading">
    <div class="mb-3 flex items-center justify-between">
      <h2 id="monthly-trend-heading" class="text-lg font-bold">月別の収支（直近6か月）</h2>
      <!-- 色の説明。読み上げでは表の見出しで分かる -->
      <ul v-if="!loading" class="flex gap-4 text-sm" aria-hidden="true">
        <li v-for="item in legend" :key="item.label" class="flex items-center gap-2">
          <span class="size-3 rounded-xs" :style="{ backgroundColor: item.color }"></span>
          {{ item.label }}
        </li>
      </ul>
    </div>

    <p v-if="loading" class="py-6 text-center text-slate-600">読み込み中...</p>

    <template v-else>
      <div class="relative h-72">
        <MonthlyBarChart :months="months" />
      </div>
      <table class="mt-4 w-full table-fixed border-collapse text-sm">
        <thead>
          <tr class="border-b border-slate-300 bg-slate-50 text-right">
            <th scope="col" class="px-3 py-2 text-left">月</th>
            <th scope="col" class="px-3 py-2">収入</th>
            <th scope="col" class="px-3 py-2">支出</th>
            <th scope="col" class="px-3 py-2">収支</th>
          </tr>
        </thead>
        <tbody>
          <tr
            v-for="row in months"
            :key="row.month"
            class="border-b border-slate-200 text-right tabular-nums"
          >
            <th scope="row" class="px-3 py-2 text-left font-normal">
              {{ formatMonthHeading(parseMonthKey(row.month)) }}
            </th>
            <td class="px-3 py-2 text-blue-700">{{ formatYen(row.income) }}</td>
            <td class="px-3 py-2 text-red-700">{{ formatYen(row.expense) }}</td>
            <td class="px-3 py-2" :class="{ 'text-red-700': row.balance < 0 }">
              {{ formatYen(row.balance) }}
            </td>
          </tr>
        </tbody>
      </table>
    </template>
  </section>
</template>
