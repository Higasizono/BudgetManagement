<script setup lang="ts">
import { computed } from 'vue'
import { ArcElement, Chart, Tooltip, type ChartOptions } from 'chart.js'
import { Pie } from 'vue-chartjs'
import type { CategoryExpense } from '@/types/summary'
import { categoryColor } from '@/utils/categoryColors'
import { formatYen } from '@/utils/format'

const props = defineProps<{
  /** カテゴリ別の支出合計（金額の大きい順） */
  expenses: CategoryExpense[]
}>()

Chart.register(ArcElement, Tooltip)

const data = computed(() => ({
  labels: props.expenses.map((expense) => expense.name),
  datasets: [
    {
      data: props.expenses.map((expense) => expense.amount),
      backgroundColor: props.expenses.map((expense) => categoryColor(expense.name)),
      hoverBackgroundColor: props.expenses.map((expense) => categoryColor(expense.name)),
      // 隣り合う色が見分けにくくても区切りが分かるよう、白い線で分ける
      borderColor: '#ffffff',
      hoverBorderColor: '#ffffff',
      // 1 つだけのときは区切るものがないので、線を引かない
      borderWidth: props.expenses.length > 1 ? 2 : 0,
    },
  ],
}))

const options: ChartOptions<'pie'> = {
  maintainAspectRatio: false,
  animation: false,
  plugins: {
    tooltip: {
      callbacks: {
        title: () => '',
        label: (item) => `${item.label} ${formatYen(item.parsed)}`,
      },
    },
  },
}
</script>

<template>
  <!-- 同じ数値を隣の表で読めるため、読み上げは名前だけにする -->
  <Pie :data="data" :options="options" aria-label="カテゴリ別支出の円グラフ" />
</template>
