// Three tabs, as in the app: Map, Today (continue reading, verse of the day, reading plans, the way into Saved) and
// Bible. The Map is in map.js. Loaded after marks.js, and started by read.html once the text is in.
const Tabs = (() => {
  // Same plans as app/Sources/Plans.swift: id, name, first book, end book, days.
  const PLANS = [['gospels', 'The Gospels in 30 days', 39, 43, 30], ['psalms', 'Psalms in 30 days', 18, 19, 30],
    ['nt', 'New Testament in 90 days', 39, 66, 90], ['year', 'The whole Bible in a year', 0, 66, 365]];
  const demo = new URLSearchParams(location.search).has('demo');   // the copy running on the landing page
  document.body.classList.toggle('demo', demo);
  let current = 'bible', started = false, verses = [], kind = 'bookmarks';
  const daily = fetch('v/today.json').then(x => x.ok ? x.json() : []).then(x => { verses = x; }).catch(() => {});

  const bar = document.createElement('div');
  bar.id = 'tabs';
  bar.setAttribute('role', 'navigation');
  bar.setAttribute('aria-label', 'Sections');
  bar.innerHTML = [['bible', 'Bible'], ['today', 'Today'], ['map', 'Map']]
    .map(([id, n]) => '<button type="button" data-tab="' + id + '">' + n + '</button>').join('');
  document.querySelector('header').after(bar);

  function select(tab) {
    current = r.dataset.view = tab;
    r.classList.toggle('wide', tab === 'map');
    bar.querySelectorAll('button').forEach(b => b.toggleAttribute('aria-current', b.dataset.tab === (tab === 'saved' ? 'today' : tab)));
  }
  const remember = () => { const at = !demo && document.getElementById('title') && find(q.value); if (at) keep('place', bible[at.b].name + ' ' + at.c); };

  const box = (label, inner, extra = '') => '<section class="card ' + extra + '"><h2>' + label + '</h2>' + inner + '</section>';
  const btn = (attrs, label, solid) => '<button type="button" class="' + (solid ? 'go' : 'soft') + '" ' + attrs + '>' + label + '</button>';

  function plan() {
    const p = PLANS.find(x => x[0] === store('plan', ''));
    if (!p) return box('Reading plan', '<p class="note">Read a little each day and keep your place.</p><div class="row">' + PLANS.map(x => btn('data-plan="' + x[0] + '"', x[1])).join('') + '</div>');
    const [, name, a, z, days] = p;
    const done = store('planDone', '').split(',').filter(Boolean).map(Number);
    let d = 0;
    while (done.includes(d)) d++;
    const chapters = bible.slice(a, z).flatMap(bk => bk.chapters.map((_, c) => bk.name + ' ' + (c + 1)));
    const today = d < days ? chapters.slice(Math.floor(d * chapters.length / days), Math.floor((d + 1) * chapters.length / days)) : [];
    return box('Reading plan', '<p><b>' + name + '</b></p><progress max="' + days + '" value="' + done.length + '" aria-label="Days read"></progress>'
      + (d < days ? '<p class="note">Day ' + (d + 1) + ' of ' + days + '</p><div class="row">' + today.map(c => btn('data-go="' + c + '"', c)).join('') + '</div><div class="row">' + btn('data-done="' + d + '"', 'Mark day ' + (d + 1) + ' read', true) + btn('data-plan=""', 'End plan') + '</div>'
        : '<p class="note">Finished. Every chapter read.</p><div class="row">' + btn('data-plan=""', 'End plan') + '</div>'));
  }

  function today() {
    const place = store('place', 'Genesis 1'), now = new Date();
    // The same day number as Calendar.ordinality(of: .day, in: .era), so the web and the app show the same verse.
    const day = Math.floor(Date.UTC(now.getFullYear(), now.getMonth(), now.getDate()) / 864e5) + 719163;
    const at = verses.length && find(verses[day % verses.length]);
    let h = '<p class="date">' + now.toLocaleDateString('en', { weekday: 'long', month: 'long', day: 'numeric' }) + '</p><h1>Today</h1>';
    if (at) {
      const k = at.b + '.' + at.c + '.' + at.from, ref = cite(key(k));
      const pl = PL.filter(x => x.book === at.b).sort((x, y) => Math.abs(x.chapter - at.c) - Math.abs(y.chapter - at.c))[0] || PL[day % PL.length];
      h += box('Verse of the day', (pl ? plate(pl, bible[pl.book].name) : '') + '<p class="verse">' + esc(Marks.words(k)) + '</p><p class="ref">' + ref + ' ' + v.value + '</p>' + reachArcs([at.b, at.c, at.from], (X[k] || []).map(key)) + '<div class="row">'
        + btn('data-go="' + ref + '"', 'Read ' + bible[at.b].name + ' ' + at.c, true) + btn('data-card="' + k + '"', 'Share') + '</div>', 'hero');
    }
    h += box('Continue reading', '<div class="row">' + btn('data-go="' + place + '"', place + ' &rarr;') + '</div>');
    const m = Marks.all(), n = m.bookmarks.length + Object.keys(m.highlights).length + Object.keys(m.notes).length;
    h += plan() + box('Saved', '<p class="note">' + (n ? 'Your bookmarks, highlights and notes.' : 'Tap any verse to keep it.') + '</p><div class="row">' + btn('data-tab="saved"', 'Open Saved &rarr;') + '</div>');
    r.innerHTML = h;
  }

  function saved() {
    const m = Marks.all();
    const keys = kind === 'bookmarks' ? m.bookmarks : Object.keys(kind === 'notes' ? m.notes : m.highlights);
    const list = keys.map(k => [k, key(k)]).filter(([k]) => Marks.words(k)).sort(([, a], [, b]) => a[0] - b[0] || a[1] - b[1] || a[2] - b[2]);
    r.innerHTML = '<h1>Saved</h1><div class="row kinds">' + [['bookmarks', 'Bookmarks'], ['highlights', 'Highlights'], ['notes', 'Notes']].map(([id, n]) => btn('data-kind="' + id + '" aria-pressed="' + (id === kind) + '"', n)).join('') + '</div>'
      + (list.length ? list.map(([k, at]) => '<button type="button" class="hit' + (k in m.highlights ? ' hl' + m.highlights[k] : '') + '" data-go="' + cite(at) + '"><b>' + esc(cite(at)) + '</b>' + esc(Marks.words(k))
        + (kind === 'notes' ? '<span class="mine">' + esc(m.notes[k]) + '</span>' : '') + '</button>').join('')
        : '<p class="note">Tap a verse to bookmark it, highlight it or write a note. It waits here. Sign in to keep it on every browser.</p>');
  }

  function open(tab, push) {
    if (tab === 'bible') return go(store('place', q.value || HOME), push);
    const draw = { today, saved, map: () => MapView.draw() }[tab];
    if (!draw) return;
    select(tab);
    draw();
    document.title = { today: 'Today', saved: 'Saved', map: 'Map' }[tab] + ' · Elah';
    if (push) { history.pushState({ tab }, '', '?tab=' + tab); scrollTo(0, 0); }
  }

  bar.onclick = e => { const b = e.target.closest('[data-tab]'); if (b) open(b.dataset.tab, true); };
  r.addEventListener('click', e => {
    const b = e.target.closest('[data-tab],[data-plan],[data-done],[data-kind],[data-card]');
    if (!b) return;
    if (b.dataset.tab) { if (b.dataset.at) MapView.at(+b.dataset.at); open(b.dataset.tab, true); if (b.dataset.at) scrollTo(0, 0); return; }
    if (b.dataset.card) return Marks.card(Marks.words(b.dataset.card), cite(key(b.dataset.card)) + ' ' + v.value);
    if (b.dataset.kind) { kind = b.dataset.kind; return saved(); }
    if (b.dataset.done !== undefined) keep('planDone', store('planDone', '').split(',').filter(Boolean).concat(b.dataset.done).join(','));
    else { keep('plan', b.dataset.plan); keep('planDone', ''); }
    today();
  });
  addEventListener('popstate', e => { if (e.state?.tab) open(e.state.tab); });
  v.onchange = () => { const tab = current; use().then(() => { if (tab !== 'bible') open(tab); }); };

  const plain = show;
  show = ref => { plain(ref); select('bible'); if (started) remember(); };

  return {
    refresh() { if (current === 'today') today(); else if (current === 'saved') saved(); },   // after a sync changes what is saved
    async start() {
      started = true;
      select('bible');
      const params = new URLSearchParams(location.search), tab = params.get('tab');
      if (params.has('q')) remember();
      if (tab && tab !== 'bible') { await daily; open(tab); scrollTo(0, 0); history.replaceState({ tab }, '', location.search); }
    },
  };
})();
