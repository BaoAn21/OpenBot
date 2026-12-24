<!--
  A demo video, or a placeholder until the clip exists.
    <DemoVideo todo="What the clip should show" />           -> dashed TODO box
    <DemoVideo src="/videos/clip.mp4" />                     -> the video
  `h` sets the height (any CSS length), default 20rem.
-->
<script setup lang="ts">
withDefaults(defineProps<{ src?: string; todo?: string; h?: string }>(), { h: '20rem' })
</script>

<template>
  <video
    v-if="src"
    :src="src"
    autoplay
    loop
    muted
    controls
    playsinline
    class="demo-video"
    :style="{ height: h }"
  />
  <div v-else class="demo-todo" :style="{ height: h }">
    <div class="demo-todo-tag">TODO video</div>
    <div class="demo-todo-text">{{ todo }}</div>
  </div>
</template>
