<script setup lang="ts">
import { computed } from 'vue'
import { formatMonthHeading, type YearMonth } from '@/utils/format'

const props = defineProps<{
  /** 表示中の年月 */
  month: YearMonth
}>()

const emit = defineEmits<{
  prev: []
  next: []
}>()

const heading = computed(() => formatMonthHeading(props.month))
</script>

<template>
  <nav class="flex items-center justify-center gap-8" aria-label="表示する月の切り替え">
    <button
      type="button"
      class="rounded border border-slate-300 px-4 py-2 hover:bg-slate-100 focus-visible:outline-2 focus-visible:outline-blue-600"
      @click="emit('prev')"
    >
      ◀ 前月
    </button>
    <h1 class="w-48 text-center text-2xl font-bold" aria-live="polite">{{ heading }}</h1>
    <button
      type="button"
      class="rounded border border-slate-300 px-4 py-2 hover:bg-slate-100 focus-visible:outline-2 focus-visible:outline-blue-600"
      @click="emit('next')"
    >
      翌月 ▶
    </button>
  </nav>
</template>
