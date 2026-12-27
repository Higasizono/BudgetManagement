<script setup lang="ts">
import type { Entry } from '@/types/entry'
import { formatDate, formatYen } from '@/utils/format'

defineProps<{
  /** 表示中の月の明細（日付の新しい順） */
  entries: Entry[]
}>()

const kindLabel = { income: '収入', expense: '支出' } as const
const amountClass = { income: 'text-blue-700', expense: 'text-red-700' } as const
</script>

<template>
  <section aria-labelledby="entry-list-heading">
    <h2 id="entry-list-heading" class="mb-3 text-lg font-bold">明細</h2>

    <table v-if="entries.length > 0" class="w-full table-fixed border-collapse text-sm">
      <thead>
        <tr class="border-b border-slate-300 bg-slate-50 text-left">
          <th scope="col" class="w-28 px-3 py-2">日付</th>
          <th scope="col" class="w-16 px-3 py-2">区分</th>
          <th scope="col" class="w-32 px-3 py-2">カテゴリ</th>
          <th scope="col" class="w-32 px-3 py-2 text-right">金額</th>
          <th scope="col" class="px-3 py-2">メモ</th>
        </tr>
      </thead>
      <tbody>
        <tr v-for="entry in entries" :key="entry.id" class="border-b border-slate-200">
          <td class="px-3 py-2 tabular-nums">{{ formatDate(entry.occurred_on) }}</td>
          <td class="px-3 py-2">{{ kindLabel[entry.kind] }}</td>
          <td class="px-3 py-2">{{ entry.category_name }}</td>
          <td class="px-3 py-2 text-right tabular-nums" :class="amountClass[entry.kind]">
            {{ formatYen(entry.amount) }}
          </td>
          <td class="truncate px-3 py-2" :title="entry.memo ?? undefined">{{ entry.memo }}</td>
        </tr>
      </tbody>
    </table>

    <p v-else class="py-6 text-center text-slate-600">この月の明細はありません</p>
  </section>
</template>
