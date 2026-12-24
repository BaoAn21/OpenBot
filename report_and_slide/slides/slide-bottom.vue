<!-- Footer on every content slide: author, short title and slide number. -->
<script setup lang="ts">
import { computed } from 'vue'
import { useSlideContext } from '@slidev/client'

const { $frontmatter, $page, $nav } = useSlideContext()
const show = computed(() => $frontmatter.layout !== 'hero')
</script>

<template>
  <div v-if="show" class="chrome-bottom">
    <span>Tran Cao Bao An · Smartphone-driven autonomous RC car</span>
    <span class="chrome-page">{{ $page }} / {{ $nav.total }}</span>
  </div>
</template>
