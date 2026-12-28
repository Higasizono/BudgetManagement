<script setup lang="ts">
import { computed } from 'vue'
import CategoryPieChart from '@/components/CategoryPieChart.vue'
import type { CategoryExpense } from '@/types/summary'
import { categoryColor } from '@/utils/categoryColors'
import { formatYen } from '@/utils/format'

const props = defineProps<{
  /** カテゴリ別の支出合計（金額の大きい順） */
  expenses: CategoryExpense[]
  /** 取得中か */
  loading: boolean
}>()

const total = computed(() => props.expenses.reduce((sum, expense) => sum + expense.amount, 0))

/** 支出合計に占める割合。0% だと支出がないように見えるため、1% に満たないときは「1%未満」にする */
function formatShare(amount: number): string {
  const percent = (amount * 100) / total.value
  return percent < 1 ? '1%未満' : `${Math.round(percent)}%`
}
</script>

<template>
  <section aria-labelledby="category-summary-heading">
    <h2 id="category-summary-heading" class="mb-3 text-lg font-bold">カテゴリ別支出</h2>

    <p v-if="loading" class="py-6 text-center text-slate-600">読み込み中...</p>

    <div v-else-if="expenses.length > 0" class="flex items-center gap-8">
      <div class="relative h-72 min-w-0 flex-1">
        <CategoryPieChart :expenses="expenses" />
      </div>
      <table class="flex-1 table-fixed border-collapse text-sm">
        <thead>
          <tr class="border-b border-slate-300 bg-slate-50 text-left">
            <th scope="col" class="px-3 py-2">カテゴリ</th>
            <th scope="col" class="px-3 py-2 text-right">金額</th>
            <th scope="col" class="px-3 py-2 text-right">割合</th>
          </tr>
        </thead>
        <tbody>
          <tr
            v-for="expense in expenses"
            :key="expense.category_id"
            class="border-b border-slate-200"
          >
            <td class="px-3 py-2">
              <span
                class="mr-2 inline-block size-3 rounded-xs"
                :style="{ backgroundColor: categoryColor(expense.name) }"
                aria-hidden="true"
              ></span
              >{{ expense.name }}
            </td>
            <td class="px-3 py-2 text-right tabular-nums">{{ formatYen(expense.amount) }}</td>
            <td class="px-3 py-2 text-right tabular-nums">{{ formatShare(expense.amount) }}</td>
          </tr>
        </tbody>
        <tfoot>
          <tr class="font-bold">
            <th scope="row" class="px-3 py-2 text-left">合計</th>
            <td class="px-3 py-2 text-right tabular-nums">{{ formatYen(total) }}</td>
            <td></td>
          </tr>
        </tfoot>
      </table>
    </div>

    <p v-else class="py-6 text-center text-slate-600">この月の支出はありません</p>
  </section>
</template>
