// Start the videos of the slide on screen from the beginning, and stop them on leaving it.
const update = () => {
  document.querySelectorAll('video').forEach((v) => {
    const active = v.closest('.bespoke-marp-active')
    if (active && !v.dataset.on) {
      v.dataset.on = '1'
      v.currentTime = 0
      v.play().catch(() => {}) // if the browser refuses, the controls still work
    } else if (!active && v.dataset.on) {
      delete v.dataset.on
      v.pause()
    }
  })
}
window.addEventListener('load', () => {
  update()
  new MutationObserver(update).observe(document.body, {
    subtree: true, attributes: true, attributeFilter: ['class'],
  })
})
