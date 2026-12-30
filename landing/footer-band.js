// The footer does the app's one job: type a passage or a few words and read it there. Under it, every strong cross
// reference between two chapters (xrefs.json, the top 7,000 pairs, after Chris Harrison and Christoph Römhild):
// point at the arcs to light a chapter up, then open it.
(() => {
  const NAMES = 'Genesis,Exodus,Leviticus,Numbers,Deuteronomy,Joshua,Judges,Ruth,1 Samuel,2 Samuel,1 Kings,2 Kings,1 Chronicles,2 Chronicles,Ezra,Nehemiah,Esther,Job,Psalms,Proverbs,Ecclesiastes,Song of Solomon,Isaiah,Jeremiah,Lamentations,Ezekiel,Daniel,Hosea,Joel,Amos,Obadiah,Jonah,Micah,Nahum,Habakkuk,Zephaniah,Haggai,Zechariah,Malachi,Matthew,Mark,Luke,John,Acts,Romans,1 Corinthians,2 Corinthians,Galatians,Ephesians,Philippians,Colossians,1 Thessalonians,2 Thessalonians,1 Timothy,2 Timothy,Titus,Philemon,Hebrews,James,1 Peter,2 Peter,1 John,2 John,3 John,Jude,Revelation'.split(',');
  const el = (tag, text, attrs = {}) => { const e = document.createElement(tag); e.textContent = text; for (const k in attrs) e.setAttribute(k, attrs[k]); return e; };

  // Look a verse up
  const form = document.getElementById('look'), found = document.getElementById('found');
  const norm = t => t.toLowerCase().replace(/[^a-z0-9]/g, '');
  let kjv;
  form.onsubmit = async e => {
    e.preventDefault();
    const typed = form.q.value.trim();
    if (!typed) return;
    found.textContent = 'Looking...';
    let bible;
    try { bible = await (kjv || (kjv = fetch('v/kjv.json').then(x => { if (!x.ok) throw 0; return x.json(); }))); }
    catch (err) { kjv = null; found.textContent = 'Could not load the text. Try again.'; return; }
    const m = typed.match(/^(.+?)\s*(\d+)?(?::(\d+))?$/), name = m && norm(m[1]);
    let b = name ? bible.findIndex(x => norm(x.name) === name) : -1;
    if (b < 0 && name) b = bible.findIndex(x => norm(x.name).startsWith(name));
    const chapter = b > -1 && bible[b].chapters[(+m[2] || 1) - 1], verse = chapter && chapter[(+m[3] || 1) - 1];
    const open = (q, label) => el('a', label, { href: 'read?q=' + encodeURIComponent(q) });
    if (verse) {
      const at = bible[b].name + ' ' + (+m[2] || 1) + ':' + (+m[3] || 1);
      return found.replaceChildren(verse, open(at, at + ' · open in Elah'));
    }
    const words = typed.toLowerCase().replace(/["“”]/g, '');
    let first, count = 0;
    bible.forEach(bk => bk.chapters.forEach(ch => ch.forEach(t => { if (t.toLowerCase().includes(words)) { count++; first = first || t; } })));
    if (count) found.replaceChildren(first, open(typed, count === 1 ? 'Open it in Elah' : 'See all ' + count.toLocaleString('en') + ' verses'));
    else found.textContent = 'No verse has that. Try John 3:16, or fewer words.';
  };

  // The arcs
  const canvas = document.getElementById('arcs'), say = document.getElementById('arcSay'), ctx = canvas.getContext('2d');
  let data, art, starts, selected = -1;
  const colours = () => [1, 2, 3, 4, 5].map(i => { const n = parseInt(getComputedStyle(canvas).getPropertyValue('--arc-' + i).trim().slice(1), 16); return [n >> 16 & 255, n >> 8 & 255, n & 255]; });
  const mix = (st, t) => { const f = Math.min(3.999, Math.max(0, t) * 4), i = Math.floor(f), u = f - i; return 'rgb(' + [0, 1, 2].map(j => Math.round(st[i][j] + (st[i + 1][j] - st[i][j]) * u)).join(',') + ')'; };
  function layout() {
    const dpr = Math.min(devicePixelRatio || 1, 2), w = canvas.width, h = canvas.height, pad = 8 * dpr, n = data.verses.length;
    const step = (w - 2 * pad) / n, base = h * 0.82;
    return { dpr, w, h, pad, n, step, base, ratio: base * 0.96 / ((w - 2 * pad) / 2), x: i => pad + (i + 0.5) * step };
  }
  function arc(g, L, st, [a, b]) {
    const rx = (L.x(b) - L.x(a)) / 2;
    if (rx <= 0) return;
    g.strokeStyle = mix(st, Math.pow((b - a) / (L.n - 1), 0.45));
    g.beginPath(); g.ellipse(L.x(a) + rx, L.base, rx, rx * L.ratio, 0, Math.PI, 0); g.stroke();
  }
  function paint() {
    if (!data) return;
    const L = layout(), st = colours();
    ctx.clearRect(0, 0, L.w, L.h);
    ctx.globalAlpha = selected < 0 ? 1 : 0.35;
    ctx.drawImage(art, 0, 0);
    ctx.globalAlpha = 1;
    if (selected < 0) return;
    ctx.lineWidth = 1.5 * L.dpr;
    data.arcs.filter(a => a[0] === selected || a[1] === selected).forEach(a => arc(ctx, L, st, a));
    ctx.fillStyle = getComputedStyle(canvas).color;
    ctx.fillRect(L.x(selected) - L.dpr, L.base, 2 * L.dpr, L.h - L.base);
  }
  function build() {
    if (!data) return;
    const dpr = Math.min(devicePixelRatio || 1, 2);
    canvas.width = Math.round(canvas.clientWidth * dpr); canvas.height = Math.round(canvas.clientHeight * dpr);
    if (!canvas.width || !canvas.height) return;
    art = document.createElement('canvas'); art.width = canvas.width; art.height = canvas.height;
    const g = art.getContext('2d'), L = layout(), st = colours(), strong = data.arcs[0][2], tall = Math.max(...data.verses);
    g.lineWidth = Math.max(0.7, L.dpr * 0.8);
    for (const a of data.arcs) { g.globalAlpha = 0.18 + 0.6 * Math.sqrt(a[2] / strong); arc(g, L, st, a); }
    g.globalAlpha = 0.9;
    data.verses.forEach((v, i) => { g.fillStyle = mix(st, i / (L.n - 1)); g.fillRect(L.pad + i * L.step, L.base + 2 * L.dpr, Math.max(1, L.step * 0.8), L.h * 0.15 * v / tall); });
    paint();
  }
  function choose(e) {
    if (!data) return;
    const box = canvas.getBoundingClientRect(), i = Math.floor((e.clientX - box.left - 8) / (box.width - 16) * data.verses.length);
    selected = Math.min(data.verses.length - 1, Math.max(0, i));
    let b = starts.length - 1;
    while (starts[b] > selected) b--;
    const at = NAMES[b] + ' ' + (selected - starts[b] + 1);
    const links = data.arcs.filter(a => a[0] === selected || a[1] === selected).length;
    say.replaceChildren(at + (links ? ', linked to ' + links + (links === 1 ? ' chapter' : ' chapters') : ', no strong links'), el('a', 'Open ' + at, { href: 'read?q=' + encodeURIComponent(at) }));
    paint();
  }
  canvas.onpointermove = choose;
  canvas.onpointerdown = choose;

  new IntersectionObserver((entries, watch) => {
    if (!entries[0].isIntersecting) return;
    watch.disconnect();
    fetch('xrefs.json').then(x => x.json()).then(d => {
      data = d;
      let n = 0;
      // chapters per book, to name the chapter under the pointer
      const counts = [50,40,27,36,34,24,21,4,31,24,22,25,29,36,10,13,10,42,150,31,12,8,66,52,5,48,12,14,3,9,1,4,7,3,3,3,2,14,4,28,16,24,21,28,16,16,13,6,6,4,4,5,3,6,4,3,1,13,5,5,3,5,1,1,1,22];
      starts = counts.map(c => (n += c) - c);
      build();
    });
  }, { rootMargin: '400px' }).observe(canvas);
  let width = 0;
  addEventListener('resize', () => { if (canvas.clientWidth !== width) { width = canvas.clientWidth; build(); } });
  matchMedia('(prefers-color-scheme: dark)').addEventListener('change', build);
})();
