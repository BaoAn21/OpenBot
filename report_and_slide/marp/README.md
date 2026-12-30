# Defense slides (Marp)

- `slides.md`: the real deck. `templates.md`: one example of every layout, to copy from.
- `theme.css`: colours, fonts, layouts. `assets/`: pictures, videos, fonts.

```bash
npm install         # once
npm run dev         # live preview at http://localhost:8080
npm run build       # writes dist/ (slides.html, slides.pdf, assets/)
npm run templates   # the same for templates.md
```

Change the chapter name in the top bar with a comment on the first slide of the chapter:
`<!-- header: AI on an edge device -->`

## On the other laptop

1. Copy the whole `dist/` folder (`slides.html` needs `assets/` beside it).
2. Open `slides.html` in Chrome or Edge. Nothing to install, no internet needed.
3. `F` fullscreen, arrow keys to move, `P` presenter view with notes and timer.
4. `slides.pdf` is the backup, without playing videos.

## Working on another computer (Steam Deck)

SteamOS keeps its system folder read-only, so everything goes in the home folder. In Desktop
Mode, open Konsole:

```bash
curl https://mise.run | sh                 # installs Node without root
~/.local/bin/mise use -g node@22
echo 'eval "$(~/.local/bin/mise activate bash)"' >> ~/.bashrc && exec bash

git clone --depth 1 --branch pushpush https://github.com/BaoAn21/OpenBot.git
cd OpenBot/report_and_slide/marp
npm ci
npm run dev                                # http://localhost:8080
```

`npm run html` needs only Node. The PDF also needs a Chrome that Marp can find; without one,
open `slides.html` in a browser and print it to PDF.
