// The Map tab: every cross reference between two chapters as one picture, as in app/Sources/ArcMap.swift.
// xrefs.json holds the same top 7,000 chapter pairs as the app's arcs.json.
const MapView = (() => {
  let data, selected = -1, faint, faintFor = '', zoom = 1, from = 0, show = 'all', strong = 0;
  // The canvas is night navy in either appearance, so it always draws with the dark arc colours (--arc-1..5).
  const NIGHT = [[242, 193, 78], [242, 138, 82], [239, 107, 134], [169, 138, 242], [110, 168, 255]];
  const load = () => data || (data = fetch('xrefs.json').then(x => x.json()));
  const mix = (st, t) => {
    const f = Math.min(st.length - 1.0001, Math.max(0, t) * (st.length - 1)), i = Math.floor(f), u = f - i;
    return 'rgb(' + [0, 1, 2].map(j => Math.round(st[i][j] + (st[i + 1][j] - st[i][j]) * u)).join(',') + ')';
  };
  const reach = (span, n) => Math.pow(span / (n - 1), 0.45);
  const place = i => { let b = bible.length - 1; while (ST[0][b] > i) b--; return bible[b].name + ' ' + (i - ST[0][b] + 1); };

  const SHOW = [['all', 'All links'], ['old', 'Old Testament'], ['new', 'New Testament'], ['book', 'This book'], ['strongest', 'Strongest']];
  const bookOf = i => { let b = bible.length - 1; while (ST[0][b] > i) b--; return b; };
  // As in ArcMap.shows: which arcs the chosen filter keeps.
  const keeps = ([a, b, w]) => {
    if (show === 'old') return b < ST[0][39];
    if (show === 'new') return a >= ST[0][39];
    if (show === 'book') { const k = bookOf(selected); return bookOf(a) === k || bookOf(b) === k; }
    return show !== 'strongest' || w >= strong;
  };

  async function draw() {
    r.innerHTML = '<h1>Map</h1><p class="note">Every arc joins two chapters that quote or echo each other. Drag along the chapters to light one up. Pinch, or use Zoom in, to get closer.</p>';
    let d;
    try { d = await load(); } catch (e) { r.insertAdjacentHTML('beforeend', '<p>Could not load the map. Reload to try again.</p>'); data = null; return; }
    if (r.dataset.view !== 'map') return;
    const n = d.verses.length;
    strong = strong || d.arcs.map(a => a[2]).sort((a, b) => b - a)[699] || 0;
    if (selected < 0) { const at = find(store('place', HOME)); selected = at ? ST[0][at.b] + at.c - 1 : 0; }
    r.insertAdjacentHTML('beforeend', '<div class="row"><select id="mapShow" aria-label="Which links">' + SHOW.map(([k, v]) => '<option value="' + k + '"' + (k === show ? ' selected' : '') + '>' + v + '</option>').join('') + '</select><button type="button" id="closer">Zoom in</button><button type="button" id="whole" hidden>Whole Bible</button></div><canvas id="arcs" aria-hidden="true"></canvas><input type="range" id="at" min="0" max="' + (n - 1) + '" value="' + selected + '" aria-label="Chapter"><div id="reached" aria-live="polite"></div><p class="note">Data: OpenBible.info cross references, CC BY.</p>');
    const canvas = document.getElementById('arcs'), slider = document.getElementById('at'), list = document.getElementById('reached');

    function paint() {
      if (!canvas.isConnected) return;
      const dpr = Math.min(devicePixelRatio || 1, 2), w = Math.round(canvas.clientWidth * dpr), h = Math.round(canvas.clientHeight * dpr);
      const st = NIGHT, pad = 8 * dpr, step = (w - 2 * pad) / n * zoom, base = h * 0.82, ratio = base * 0.96 / ((w - 2 * pad) / 2);
      const x = i => pad + (i - from + 0.5) * step;
      const arc = (g, [a, b]) => {
        const rx = (x(b) - x(a)) / 2;
        if (rx <= 0) return;
        g.strokeStyle = mix(st, reach(b - a, n));
        g.beginPath(); g.ellipse(x(a) + rx, base, rx, rx * ratio, 0, Math.PI, 0); g.stroke();
      };
      const want = [w, h, zoom, from, show, show === 'book' ? bookOf(selected) : ''].join();
      if (faintFor !== want) {   // every arc once, dim; only the chosen chapter's arcs are redrawn on a drag
        faint = document.createElement('canvas'); faint.width = w; faint.height = h; faintFor = want;
        const g = faint.getContext('2d'), tall = Math.max(...d.verses);
        g.globalAlpha = 0.14; g.lineWidth = 0.6 * dpr;
        d.arcs.filter(keeps).forEach(a => arc(g, a));
        g.globalAlpha = 0.5;
        d.verses.forEach((count, i) => { g.fillStyle = mix(st, i / (n - 1)); g.fillRect(x(i) - step / 2, base + 2 * dpr, Math.max(dpr * 0.6, step * 0.8), h * 0.15 * count / tall); });
      }
      canvas.width = w; canvas.height = h;
      const g = canvas.getContext('2d');
      g.drawImage(faint, 0, 0);
      g.lineWidth = 1.4 * dpr;
      d.arcs.filter(a => (a[0] === selected || a[1] === selected) && keeps(a)).forEach(a => arc(g, a));
      g.fillStyle = '#fff';
      g.fillRect(x(selected) - dpr, base, 2 * dpr, h - base);
    }
    function choose(i) {
      selected = Math.min(n - 1, Math.max(0, i));
      slider.value = selected;
      slider.setAttribute('aria-valuetext', place(selected));
      paint();
      const links = d.arcs.filter(a => (a[0] === selected || a[1] === selected) && keeps(a)).map(a => [a[0] === selected ? a[1] : a[0], a[2]]).sort((a, b) => b[1] - a[1]);
      const st = stops('arc');
      list.innerHTML = '<h2>' + esc(place(selected)) + '</h2><div class="row"><button type="button" class="go" data-go="' + place(selected) + '">Read ' + esc(place(selected)) + '</button></div>'
        + '<p class="note">' + (links.length ? 'Reaches ' + links.length + (links.length === 1 ? ' chapter' : ' chapters') + ', strongest first' : 'No strong links from this chapter') + '</p><div class="xr">'
        + links.slice(0, 40).map(([i]) => '<button type="button" data-go="' + place(i) + '" style="--c:' + mix(st, reach(Math.abs(i - selected), n)) + '">' + esc(place(i)) + '</button>').join('') + '</div>';
    }
    // Wheel or two fingers zoom about the pointer. At full width a drag lights chapters; zoomed in, it slides the view.
    const frac = x => { const box = canvas.getBoundingClientRect(); return (x - box.left - 8) / (box.width - 16); };
    const at = e => choose(Math.floor(from + frac(e.clientX) * n / zoom));
    const view = (z, f) => { zoom = Math.min(24, Math.max(1, z)); from = Math.min(n - n / zoom, Math.max(0, f)); document.getElementById('whole').hidden = zoom === 1; paint(); };
    const about = (x, z) => { const f = frac(x), under = from + f * n / zoom; z = Math.min(24, Math.max(1, z)); view(z, under - f * n / z); };
    const fingers = new Map();
    let gap = 0, last = 0, moved = false;
    canvas.onpointerdown = e => { canvas.setPointerCapture(e.pointerId); fingers.set(e.pointerId, e.clientX); last = e.clientX; moved = false; gap = 0; if (zoom === 1 && fingers.size === 1) at(e); };
    canvas.onpointermove = e => {
      if (!fingers.has(e.pointerId)) return;
      fingers.set(e.pointerId, e.clientX);
      if (fingers.size === 2) {
        const [a, b] = [...fingers.values()], now = Math.abs(a - b) || 1;
        if (gap) about((a + b) / 2, zoom * now / gap);
        gap = now; moved = true;
      } else if (zoom === 1) at(e);
      else { if (Math.abs(e.clientX - last) > 2) moved = true; view(zoom, from - (e.clientX - last) / (canvas.clientWidth - 16) * n / zoom); last = e.clientX; }
    };
    canvas.onpointerup = e => { if (zoom > 1 && !moved) at(e); fingers.delete(e.pointerId); };
    canvas.onpointercancel = e => fingers.delete(e.pointerId);
    canvas.onwheel = e => { if (!e.ctrlKey && !e.metaKey) return; e.preventDefault(); about(e.clientX, zoom * Math.exp(-e.deltaY / 100)); };
    let pinched = 1;   // Safari on a Mac sends a trackpad pinch as gesture events, with no fingers down
    canvas.addEventListener('gesturestart', e => { e.preventDefault(); pinched = zoom; });
    canvas.addEventListener('gesturechange', e => { e.preventDefault(); if (!fingers.size) about(e.clientX, pinched * e.scale); });
    document.getElementById('closer').onclick = () => { const z = Math.min(24, zoom * 3); view(z, selected + 0.5 - n / z / 2); };
    document.getElementById('whole').onclick = () => view(1, 0);
    document.getElementById('whole').hidden = zoom === 1;
    document.getElementById('mapShow').onchange = e => { show = e.target.value; choose(selected); };
    slider.oninput = () => choose(+slider.value);
    new ResizeObserver(paint).observe(canvas);
    dark.addEventListener('change', () => { if (canvas.isConnected) choose(selected); });
    choose(selected);
  }
  return { draw, at: i => { selected = i; } };
})();
