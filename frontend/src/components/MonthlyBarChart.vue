<script setup lang="ts">
import { computed } from 'vue'
import {
  BarElement,
  CategoryScale,
  Chart,
  LinearScale,
  Tooltip,
  type ChartDataset,
  type ChartOptions,
} from 'chart.js'
import { Bar } from 'vue-chartjs'
import type { MonthlyBalance } from '@/types/monthlyTrend'
import { formatMonthHeading, formatYen, parseMonthKey } from '@/utils/format'
import { EXPENSE_COLOR, INCOME_COLOR } from '@/utils/kindColors'

const props = defineProps<{
  /** 月ごとの収支（古い順） */
  months: MonthlyBalance[]
}>()

Chart.register(BarElement, CategoryScale, LinearScale, Tooltip)

function dataset(label: string, amounts: number[], color: string): ChartDataset<'bar', number[]> {
  return {
    label,
    data: amounts,
    backgroundColor: color,
    hoverBackgroundColor: color,
    borderRadius: 4,
    // 同じ月の 2 本は寄せ、月と月の間を広く空ける
    categoryPercentage: 0.45,
    barPercentage: 0.94,
  }
}

const data = computed(() => ({
  labels: props.months.map(({ month }) => `${parseMonthKey(month).month}月`),
  datasets: [
    dataset(
      '収入',
      props.months.map(({ income }) => income),
      INCOME_COLOR,
    ),
    dataset(
      '支出',
      props.months.map(({ expense }) => expense),
      EXPENSE_COLOR,
    ),
  ],
}))

const options = computed<ChartOptions<'bar'>>(() => {
  const isEmpty = props.months.every(({ income, expense }) => income === 0 && expense === 0)
  return {
    maintainAspectRatio: false,
    animation: false,
    // 棒に重ならなくても、その月の上なら収入と支出をまとめて表示する
    interaction: { mode: 'index', intersect: false },
    scales: {
      x: { grid: { display: false } },
      y: {
        beginAtZero: true,
        // すべて 0 円だと目盛りが 1 円までになるため、上限を決めておく
        suggestedMax: isEmpty ? 100_000 : undefined,
        border: { display: false },
        ticks: { precision: 0, maxTicksLimit: 6, callback: (value) => formatYen(Number(value)) },
      },
    },
    plugins: {
      tooltip: {
        callbacks: {
          title: ([item]) => {
            const row = item && props.months[item.dataIndex]
            return row ? formatMonthHeading(parseMonthKey(row.month)) : ''
          },
          label: (item) => `${item.dataset.label} ${formatYen(item.parsed.y ?? 0)}`,
        },
      },
    },
  }
})
</script>

<template>
  <!-- 同じ数値を下の表で読めるため、読み上げは名前だけにする -->
  <Bar :data="data" :options="options" aria-label="月別の収支の棒グラフ" />
</template>
