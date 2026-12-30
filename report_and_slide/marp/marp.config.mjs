export default {
  themeSet: ['./theme.css'],
  html: true, // needed for <div class="cols">, <video> and <script>
  allowLocalFiles: true, // the PDF needs it to load the images
  // The default emoji come from an online CDN; use the computer's own instead.
  options: { emoji: { shortcode: true, unicode: false } },
}
