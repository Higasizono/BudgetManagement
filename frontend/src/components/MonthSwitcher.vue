<script setup lang="ts">
import { computed } from 'vue'
import { isMonthInRange } from '@/utils/dateRange'
import { formatMonthHeading, shiftMonth, type YearMonth } from '@/utils/format'

const props = defineProps<{
  /** 表示中の年月 */
  month: YearMonth
}>()

const emit = defineEmits<{
  prev: []
  next: []
}>()

const heading = computed(() => formatMonthHeading(props.month))
const canGoPrev = computed(() => isMonthInRange(shiftMonth(props.month, -1)))
const canGoNext = computed(() => isMonthInRange(shiftMonth(props.month, 1)))
</script>

<template>
  <nav class="flex items-center justify-center gap-8" aria-label="表示する月の切り替え">
    <button
      type="button"
      class="rounded border border-slate-300 px-4 py-2 hover:bg-slate-100 disabled:cursor-not-allowed disabled:opacity-50 focus-visible:outline-2 focus-visible:outline-blue-600"
      :disabled="!canGoPrev"
      @click="emit('prev')"
    >
      ◀ 前月
    </button>
    <h1 class="w-48 text-center text-2xl font-bold" aria-live="polite">{{ heading }}</h1>
    <button
      type="button"
      class="rounded border border-slate-300 px-4 py-2 hover:bg-slate-100 disabled:cursor-not-allowed disabled:opacity-50 focus-visible:outline-2 focus-visible:outline-blue-600"
      :disabled="!canGoNext"
      @click="emit('next')"
    >
      翌月 ▶
    </button>
  </nav>
</template>
