// Autopilot runs: Session logs, takeovers per minute per model, the report plots, and your
// takeovers extracted into the inbox as training data.
import { h, clear, api, attempt, fmtS, recDate, fileUrl, jobLog, recStats, shareBar } from '../lib.js';
import { dropzone } from '../upload.js';

export async function render(view) {
  // The ticks live in localStorage: they survive going to the player and back, a reload, and
  // are shared with other tabs of this page (the storage event below).
  const KEY = 'fb.runs.selected';
  const loadTicks = () => { try { return JSON.parse(localStorage.getItem(KEY) || '[]'); } catch { return []; } };
  const saveTicks = () => { try { localStorage.setItem(KEY, JSON.stringify([...selected])); } catch { /* private window */ } };
  const selected = new Set(loadTicks());
  const out = h('div');
  const top = h('div');
  const body = h('div', {}, h('div', { class: 'empty' }, 'Loading…'));
  view.append(
    h('div', { class: 'page-head' }, h('h1', {}, 'Autopilot runs'),
      h('span', { class: 'muted' }, 'Autopilot Session logs (Logging switch). Takeovers per minute of model driving is the number to compare models by.')),
    top, out, body);
  let data = { runs: [], zips: [], removed: [] };

  async function job(path, payload) {
    const j = await attempt(() => api(path, payload));
    if (!j) return;
    out.firstChild?.stop?.();
    clear(out, h('div', { class: 'card' }, jobLog(j, { tall: true, onDone: () => load() })));
    out.scrollIntoView({ behavior: 'smooth' });
  }

  function perModel(runs) {
    const agg = new Map();
    for (const r of runs) for (const p of r.per_model) {
      const k = `${p.direction} ${p.model}`;
      const a = agg.get(k) || { direction: p.direction, model: p.model, model_s: 0, human_s: 0, takeovers: 0, runs: 0 };
      a.model_s += p.model_s; a.human_s += p.human_s; a.takeovers += p.takeovers; a.runs += 1;
      agg.set(k, a);
    }
    return [...agg.values()].sort((a, b) => b.model_s - a.model_s);
  }

  // The cards above the runs: they follow the selection, so ticking a run redraws only these.
  function drawTop() {
    const runs = data.runs;
    const pool = selected.size ? runs.filter((r) => selected.has(r.name)) : runs;
    const agg = perModel(pool);
    const names = [...selected];
    const addCard = h('div', { class: 'card' }, h('h2', {}, 'Add runs'),
      dropzone({ hint: 'Drop autopilot_*.zip from the phone (Documents/OpenBot/) here, or', onDone: load }),
      data.zips.length ? h('div', { class: 'row', style: { marginTop: '8px' } },
        h('span', { class: 'tag warn' }, `${data.zips.length} zip(s) not unpacked`),
        h('button', { class: 'small', onclick: async () => { await attempt(() => api('runs/unpack', {}), 'Unpacked'); load(); } }, 'Unpack')) : null);
    const actionsCard = h('div', { class: 'card' }, h('h2', {}, 'Actions'),
      h('div', { class: 'dim', style: { marginBottom: '8px' } }, selected.size ? `${selected.size} run(s) selected.` : 'Tick runs below (Report works on all when none is ticked).'),
      h('div', { class: 'row' },
        h('button', { onclick: () => job('runs/report', { runs: names }) }, 'Report (plots)'),
        h('button', { disabled: !selected.size, onclick: () => job('runs/extract', { runs: names, dry_run: true }) }, 'Preview extract'),
        h('button', { class: 'primary', disabled: !selected.size, onclick: () => {
          if (confirm(`Extract your takeovers from ${selected.size} run(s) into the inbox?`)) job('runs/extract', { runs: names });
        } }, 'Extract takeovers → inbox')),
      h('div', { class: 'muted', style: { fontSize: '12px', marginTop: '8px' } },
        'Extract keeps only the frames you drove, minus 0.3 s at each end of a takeover. Split them as their own session (test share 0) so you choose which models train on them.'));
    const aggCard = h('div', { class: 'card' }, h('h2', {}, `Per model (${selected.size ? selected.size + ' selected runs' : 'all runs'})`),
      agg.length ? h('table', {},
        h('thead', {}, h('tr', {}, h('th', {}, 'Model'), h('th', { class: 'num' }, 'runs'), h('th', { class: 'num' }, 'model drove'), h('th', { class: 'num' }, 'you drove'), h('th', { class: 'num' }, 'takeovers'), h('th', { class: 'num' }, 'takeovers/min'))),
        h('tbody', {}, agg.map((a) => h('tr', {},
          h('td', {}, h('span', { class: `tag ${a.direction}` }, a.direction), ' ', h('span', { class: 'mono' }, a.model || '(none)')),
          h('td', { class: 'num' }, a.runs),
          h('td', { class: 'num' }, fmtS(a.model_s)), h('td', { class: 'num' }, fmtS(a.human_s)),
          h('td', { class: 'num' }, a.takeovers),
          h('td', { class: 'num' }, h('b', {}, a.model_s ? (a.takeovers / (a.model_s / 60)).toFixed(1) : '–'))))))
        : h('div', { class: 'muted' }, 'No runs.'),
      h('div', { class: 'muted', style: { fontSize: '12px', marginTop: '6px' } }, 'Short runs that start just before a hard turn inflate the rate; compare models on similar runs.'));
    clear(top, h('div', { class: 'grid2' }, h('div', {}, addCard, actionsCard), aggCard));
  }

  function select(name, on, cardEl) {
    on ? selected.add(name) : selected.delete(name);
    saveTicks();
    cardEl?.classList.toggle('selected', on);
    drawTop();
  }

  function card(r) {
    // Links, not buttons, so ctrl/middle-click opens the player in a new tab.
    const playUrl = `#/play?path=${encodeURIComponent(r.path)}&back=runs`;
    const el = h('div', { class: 'rec' + (selected.has(r.name) ? ' selected' : '') });
    const w = r.who_s;
    el.append(
      h('a', { href: playUrl }, r.thumb ? h('img', { class: 'thumb', src: fileUrl(r.thumb), loading: 'lazy', alt: '' }) : h('div', { class: 'thumb' })),
      h('div', { class: 'body' },
        h('label', { class: 'row', style: { cursor: 'pointer' } },
          h('input', { type: 'checkbox', checked: selected.has(r.name), onchange: (e) => select(r.name, e.target.checked, el) }),
          h('span', { class: 'title' }, recDate(r.name) || r.name),
          h('span', { class: 'spacer' }),
          h('span', { class: 'muted' }, fmtS(r.seconds))),
        r.per_model.map((p) => h('div', { class: 'nowrap', style: { overflow: 'hidden', textOverflow: 'ellipsis' } },
          h('span', { class: `tag ${p.direction}` }, p.direction), ' ', h('span', { class: 'mono', style: { fontSize: '12px' } }, p.model || '(none)'))),
        h('div', { class: 'row' },
          (r.throttle_modes || []).map((m) => h('span', { class: 'tag' }, `${m} throttle`)),
          h('span', { class: 'dim' }, `${r.takeovers} takeover${r.takeovers === 1 ? '' : 's'}`, r.per_min != null ? ` · ${r.per_min}/min` : '')),
        w ? shareBar('driver', [['model', w.model, 'var(--series-3)'], ['you', w.human, 'var(--bad)'], ['pause', w.other, 'var(--border)']]) : null,
        recStats(r),
        r.error ? h('span', { class: 'tag bad', title: r.error }, '✕ unreadable') : null,
        r.extracted ? h('div', {}, h('span', { class: 'tag good', title: r.extracted }, '✓ takeovers extracted')) : null,
        h('div', { class: 'actions' },
          h('a', { class: 'btn small', href: playUrl }, '▶ Play'),
          r.report ? h('a', { class: 'btn small', href: fileUrl(r.report), target: '_blank', title: 'autopilot_report.png' }, 'plot') : null,
          h('span', { class: 'spacer' }),
          h('button', { class: 'small danger', onclick: async () => {
            if (!confirm(`Remove ${r.name}? It moves to autopilot_runs/.removed/ and can be restored at the bottom of this page.`)) return;
            if (await attempt(() => api('runs/remove', { name: r.name }), `${r.name} removed`)) load();
          } }, 'Remove'))));
    return el;
  }

  function draw() {
    drawTop();
    const runs = data.runs;
    const allSelected = runs.length > 0 && selected.size === runs.length;
    clear(body,
      runs.length ? h('div', { class: 'row', style: { margin: '4px 0 8px' } },
        h('label', { class: 'check', style: { margin: 0 } },
          h('input', { type: 'checkbox', checked: allSelected, onchange: (e) => { runs.forEach((r) => (e.target.checked ? selected.add(r.name) : selected.delete(r.name))); saveTicks(); draw(); } }),
          h('span', {}, `all ${runs.length} runs`))) : null,
      runs.length ? h('div', { class: 'cards' }, runs.map(card)) : h('div', { class: 'card empty' }, 'No runs yet. Turn on Logging on the Autopilot Session screen and upload the zip.'),
      data.removed.length ? h('details', { class: 'card', style: { marginTop: '12px' } },
        h('summary', {}, `Removed (${data.removed.length})`),
        h('table', {}, h('tbody', {}, data.removed.map((name) => h('tr', {},
          h('td', { class: 'mono' }, name),
          h('td', { class: 'right' }, h('button', { class: 'small', onclick: async () => {
            if (await attempt(() => api('runs/restore', { name }), `${name} restored`)) load();
          } }, 'Restore'))))))) : null);
  }

  async function load() {
    data = await api('runs');
    for (const n of [...selected]) if (!data.runs.some((r) => r.name === n)) selected.delete(n);
    saveTicks();
    draw();
  }
  const onStorage = (e) => {
    if (e.key !== KEY) return;
    selected.clear();
    for (const n of loadTicks()) selected.add(n);
    draw();
  };
  window.addEventListener('storage', onStorage);
  await load();
  return () => { out.firstChild?.stop?.(); window.removeEventListener('storage', onStorage); };
}
