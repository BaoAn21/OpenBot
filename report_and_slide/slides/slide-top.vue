<!--
  Header on every content slide: the current section and the logo. A slide's section comes
  from its frontmatter `part`, mapped through SECTIONS below (other parts, e.g. Backup, are
  shown as they are).
-->
<script setup lang="ts">
import { computed } from 'vue'
import { useSlideContext } from '@slidev/client'

const SECTIONS = [
  { name: 'Introduction', parts: ['Outline', 'Motivation', 'Goal'] },
  { name: 'Platform', parts: ['Platform'] },
  { name: 'Learning', parts: ['Learning'] },
  { name: 'Evaluation', parts: ['Evaluation'] },
  { name: 'Driver assistance', parts: ['Driver assistance'] },
  { name: 'Conclusion', parts: ['Wrap-up'] },
]

const { $frontmatter, $page, $nav } = useSlideContext()
const show = computed(() => $frontmatter.layout !== 'hero')

// Slide numbers of each section, in order.
const sections = computed(() => SECTIONS.map(s => ({
  name: s.name,
  pages: $nav.value.slides
    .filter(r => s.parts.includes(r.meta?.slide?.frontmatter?.part))
    .map(r => r.no),
})))
const current = computed(() => sections.value.findIndex(s => s.pages.includes($page.value)))
</script>

<template>
  <div v-if="show" class="chrome-top">
    <span class="chrome-sec">{{ current >= 0 ? sections[current].name : $frontmatter.part }}</span>
    <img src="/hcmut_logo.png" class="chrome-logo" alt="HCMUT" />
  </div>
</template>
