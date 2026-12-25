<!--
  A demo video, or a placeholder until the clip exists.
    <DemoVideo todo="What the clip should show" />           -> dashed TODO box
    <DemoVideo src="/videos/clip.mp4" />                     -> the video
  `h` sets the height (any CSS length), default 20rem.
  A still frame <clip>.poster.jpg next to the video is its poster, and replaces it in an
  export (PDF/PPTX), where the buttons are hidden.
  The video starts paused and muted; the buttons below it (or a click on the video) play,
  pause and restart it, and it pauses when the slide is left.
-->
<script setup lang="ts">
import { computed, ref } from 'vue'
import { onSlideLeave, useNav } from '@slidev/client'

const props = withDefaults(defineProps<{ src?: string; todo?: string; h?: string }>(), { h: '20rem' })
const { isPrintMode } = useNav()
const poster = computed(() => props.src?.replace(/\.[^./]+$/, '.poster.jpg'))

const video = ref<HTMLVideoElement>()
const playing = ref(false)

function toggle(e: Event) {
  ;(e.currentTarget as HTMLElement).blur() // so Space/arrows keep moving the slides
  const v = video.value
  if (!v) return
  if (v.paused) v.play()
  else v.pause()
}

function restart(e: Event) {
  ;(e.currentTarget as HTMLElement).blur()
  const v = video.value
  if (!v) return
  v.currentTime = 0
  v.play()
}

onSlideLeave(() => video.value?.pause())
</script>

<template>
  <div v-if="src && isPrintMode" class="demo-wrap">
    <img :src="poster" class="demo-video" :style="{ height: h }" />
  </div>
  <div v-else-if="src" class="demo-wrap">
    <video
      ref="video"
      :src="src"
      :poster="poster"
      loop
      muted
      playsinline
      preload="metadata"
      class="demo-video"
      :style="{ height: h }"
      @click="toggle"
      @play="playing = true"
      @pause="playing = false"
    />
    <div class="demo-buttons">
      <button @click="toggle">{{ playing ? '❚❚ Pause' : '▶ Play' }}</button>
      <button @click="restart">↺ Restart</button>
    </div>
  </div>
  <div v-else class="demo-todo" :style="{ height: h }">
    <div class="demo-todo-tag">TODO video</div>
    <div class="demo-todo-text">{{ todo }}</div>
  </div>
</template>
