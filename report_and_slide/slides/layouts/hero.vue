<!--
  Full-bleed photo slide (title, part dividers, thank you).
    layout: hero
    image: /fig/photo.jpg   (optional; without it the slide is a navy-to-blue gradient)
    light: true             (optional; white background, navy text)
-->
<script setup lang="ts">
import { computed } from 'vue'

const props = defineProps<{ image?: string; light?: boolean }>()

const background = computed(() => {
  if (props.light) return 'none'
  const shade = 'linear-gradient(100deg, rgba(3, 32, 110, 0.90) 0%, rgba(3, 25, 80, 0.74) 55%, rgba(3, 25, 80, 0.45) 100%)'
  return props.image ? `${shade}, url(${props.image})` : 'linear-gradient(120deg, #032b91 0%, #0a4fb8 60%, #1488db 100%)'
})
</script>

<template>
  <div class="slidev-layout hero" :class="{ light }" :style="{ backgroundImage: background }">
    <slot />
  </div>
</template>
