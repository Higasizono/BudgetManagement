<script setup lang="ts">
import { useTemplateRef } from 'vue'

const {
  type = 'button',
  variant = 'secondary',
  size = 'md',
} = defineProps<{
  type?: 'button' | 'submit'
  /** 見た目。primary: 主な操作 / secondary: その他の操作 / danger: 削除の確定 / danger-outline: 削除の開始 */
  variant?: 'primary' | 'secondary' | 'danger' | 'danger-outline'
  size?: 'xs' | 'sm' | 'md'
}>()

const button = useTemplateRef<HTMLButtonElement>('button')
defineExpose({ focus: () => button.value?.focus() })

const variantClass = {
  primary: 'bg-blue-700 font-bold text-white hover:bg-blue-800 disabled:bg-slate-400',
  secondary: 'border border-slate-300 hover:bg-slate-100 disabled:opacity-50',
  danger: 'bg-red-700 font-bold text-white hover:bg-red-800 disabled:bg-slate-400',
  'danger-outline': 'border border-red-300 text-red-700 hover:bg-red-50 disabled:opacity-50',
} as const
const sizeClass = { xs: 'px-2 py-1', sm: 'px-3 py-1', md: 'px-4 py-2' } as const
</script>

<template>
  <button
    ref="button"
    :type="type"
    class="rounded focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-blue-600 disabled:cursor-not-allowed"
    :class="[variantClass[variant], sizeClass[size]]"
  >
    <slot />
  </button>
</template>
