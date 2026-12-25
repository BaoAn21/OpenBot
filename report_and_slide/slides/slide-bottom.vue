<!-- Slide number on every content slide. -->
<script setup lang="ts">
import { computed } from 'vue'
import { useSlideContext } from '@slidev/client'

const { $frontmatter, $page, $nav } = useSlideContext()
const show = computed(() => $frontmatter.layout !== 'hero')
</script>

<template>
  <div v-if="show" class="chrome-bottom">
    <span class="chrome-page">{{ $page }}</span>
  </div>
</template>
