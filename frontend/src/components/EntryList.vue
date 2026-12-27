<script setup lang="ts">
import { useTemplateRef } from 'vue'
import type { Entry } from '@/types/entry'
import { formatDate, formatYen } from '@/utils/format'

defineProps<{
  /** 表示中の月の明細（日付の新しい順） */
  entries: Entry[]
  /** 取得中か。取得中も「＋ 明細を追加」ボタンは残す（フォーカスを失わないため） */
  loading: boolean
}>()

const emit = defineEmits<{
  add: []
  edit: [entry: Entry]
  delete: [entry: Entry]
}>()

const addButton = useTemplateRef<HTMLButtonElement>('addButton')
defineExpose({
  /** 「＋ 明細を追加」ボタンにフォーカスを当てる */
  focusAddButton: () => addButton.value?.focus(),
})

const kindLabel = { income: '収入', expense: '支出' } as const
const amountClass = { income: 'text-blue-700', expense: 'text-red-700' } as const
</script>

<template>
  <section aria-labelledby="entry-list-heading">
    <div class="mb-3 flex items-center justify-between">
      <h2 id="entry-list-heading" class="text-lg font-bold">明細</h2>
      <button
        ref="addButton"
        type="button"
        class="rounded bg-blue-700 px-4 py-2 font-bold text-white hover:bg-blue-800 focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-blue-600"
        @click="emit('add')"
      >
        ＋ 明細を追加
      </button>
    </div>

    <p v-if="loading" class="py-6 text-center text-slate-600">読み込み中...</p>

    <table v-else-if="entries.length > 0" class="w-full table-fixed border-collapse text-sm">
      <thead>
        <tr class="border-b border-slate-300 bg-slate-50 text-left">
          <th scope="col" class="w-28 px-3 py-2">日付</th>
          <th scope="col" class="w-16 px-3 py-2">区分</th>
          <th scope="col" class="w-32 px-3 py-2">カテゴリ</th>
          <th scope="col" class="w-32 px-3 py-2 text-right">金額</th>
          <th scope="col" class="px-3 py-2">メモ</th>
          <th scope="col" class="w-36 px-3 py-2">操作</th>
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
          <td class="px-3 py-2">
            <div class="flex gap-2">
              <button
                type="button"
                class="rounded border border-slate-300 px-2 py-1 hover:bg-slate-100 focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-blue-600"
                :aria-label="`編集 ${formatDate(entry.occurred_on)} ${entry.category_name} ${formatYen(entry.amount)}`"
                @click="emit('edit', entry)"
              >
                編集
              </button>
              <button
                type="button"
                class="rounded border border-red-300 px-2 py-1 text-red-700 hover:bg-red-50 focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-blue-600"
                :aria-label="`削除 ${formatDate(entry.occurred_on)} ${entry.category_name} ${formatYen(entry.amount)}`"
                @click="emit('delete', entry)"
              >
                削除
              </button>
            </div>
          </td>
        </tr>
      </tbody>
    </table>

    <p v-else class="py-6 text-center text-slate-600">この月の明細はありません</p>
  </section>
</template>
