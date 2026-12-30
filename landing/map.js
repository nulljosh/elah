// The Map tab: every cross reference between two chapters as one picture, as in app/Sources/ArcMap.swift.
// xrefs.json holds the same top 7,000 chapter pairs as the app's arcs.json.
const MapView = (() => {
  let data, selected = -1, faint, faintFor = '';
  // The canvas is night navy in either appearance, so it always draws with the dark arc colours (--arc-1..5).
  const NIGHT = [[242, 193, 78], [242, 138, 82], [239, 107, 134], [169, 138, 242], [110, 168, 255]];
  const load = () => data || (data = fetch('xrefs.json').then(x => x.json()));
  const mix = (st, t) => {
    const f = Math.min(st.length - 1.0001, Math.max(0, t) * (st.length - 1)), i = Math.floor(f), u = f - i;
    return 'rgb(' + [0, 1, 2].map(j => Math.round(st[i][j] + (st[i + 1][j] - st[i][j]) * u)).join(',') + ')';
  };
  const reach = (span, n) => Math.pow(span / (n - 1), 0.45);
  const place = i => { let b = bible.length - 1; while (ST[0][b] > i) b--; return bible[b].name + ' ' + (i - ST[0][b] + 1); };

  async function draw() {
    r.innerHTML = '<h1>Map</h1><p class="note">Every arc joins two chapters that quote or echo each other. Drag along the chapters to light one up.</p>';
    let d;
    try { d = await load(); } catch (e) { r.insertAdjacentHTML('beforeend', '<p>Could not load the map. Reload to try again.</p>'); data = null; return; }
    if (r.dataset.view !== 'map') return;
    const n = d.verses.length;
    if (selected < 0) { const at = find(store('place', HOME)); selected = at ? ST[0][at.b] + at.c - 1 : 0; }
    r.insertAdjacentHTML('beforeend', '<canvas id="arcs" aria-hidden="true"></canvas><input type="range" id="at" min="0" max="' + (n - 1) + '" value="' + selected + '" aria-label="Chapter"><div id="reached" aria-live="polite"></div><p class="note">Data: OpenBible.info cross references, CC BY.</p>');
    const canvas = document.getElementById('arcs'), slider = document.getElementById('at'), list = document.getElementById('reached');

    function paint() {
      if (!canvas.isConnected) return;
      const dpr = Math.min(devicePixelRatio || 1, 2), w = Math.round(canvas.clientWidth * dpr), h = Math.round(canvas.clientHeight * dpr);
      const st = NIGHT, pad = 8 * dpr, step = (w - 2 * pad) / n, base = h * 0.82, ratio = base * 0.96 / ((w - 2 * pad) / 2);
      const x = i => pad + (i + 0.5) * step;
      const arc = (g, [a, b]) => {
        const rx = (x(b) - x(a)) / 2;
        if (rx <= 0) return;
        g.strokeStyle = mix(st, reach(b - a, n));
        g.beginPath(); g.ellipse(x(a) + rx, base, rx, rx * ratio, 0, Math.PI, 0); g.stroke();
      };
      const want = w + 'x' + h;
      if (faintFor !== want) {   // every arc once, dim; only the chosen chapter's arcs are redrawn on a drag
        faint = document.createElement('canvas'); faint.width = w; faint.height = h; faintFor = want;
        const g = faint.getContext('2d'), tall = Math.max(...d.verses);
        g.globalAlpha = 0.14; g.lineWidth = 0.6 * dpr;
        d.arcs.forEach(a => arc(g, a));
        g.globalAlpha = 0.5;
        d.verses.forEach((count, i) => { g.fillStyle = mix(st, i / (n - 1)); g.fillRect(pad + i * step, base + 2 * dpr, Math.max(dpr * 0.6, step * 0.8), h * 0.15 * count / tall); });
      }
      canvas.width = w; canvas.height = h;
      const g = canvas.getContext('2d');
      g.drawImage(faint, 0, 0);
      g.lineWidth = 1.4 * dpr;
      d.arcs.filter(a => a[0] === selected || a[1] === selected).forEach(a => arc(g, a));
      g.fillStyle = '#fff';
      g.fillRect(x(selected) - dpr, base, 2 * dpr, h - base);
    }
    function choose(i) {
      selected = Math.min(n - 1, Math.max(0, i));
      slider.value = selected;
      slider.setAttribute('aria-valuetext', place(selected));
      paint();
      const links = d.arcs.filter(a => a[0] === selected || a[1] === selected).map(a => [a[0] === selected ? a[1] : a[0], a[2]]).sort((a, b) => b[1] - a[1]);
      const st = stops('arc');
      list.innerHTML = '<h2>' + esc(place(selected)) + '</h2><div class="row"><button type="button" class="go" data-go="' + place(selected) + '">Read ' + esc(place(selected)) + '</button></div>'
        + '<p class="note">' + (links.length ? 'Reaches ' + links.length + (links.length === 1 ? ' chapter' : ' chapters') + ', strongest first' : 'No strong links from this chapter') + '</p><div class="xr">'
        + links.slice(0, 40).map(([i]) => '<button type="button" data-go="' + place(i) + '" style="--c:' + mix(st, reach(Math.abs(i - selected), n)) + '">' + esc(place(i)) + '</button>').join('') + '</div>';
    }
    const at = e => { const box = canvas.getBoundingClientRect(); choose(Math.floor((e.clientX - box.left - 8) / (box.width - 16) * n)); };
    canvas.onpointerdown = e => { canvas.setPointerCapture(e.pointerId); at(e); };
    canvas.onpointermove = e => { if (e.buttons) at(e); };
    slider.oninput = () => choose(+slider.value);
    new ResizeObserver(paint).observe(canvas);
    dark.addEventListener('change', () => { if (canvas.isConnected) choose(selected); });
    choose(selected);
  }
  return { draw, at: i => { selected = i; } };
})();
