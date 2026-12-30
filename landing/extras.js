// What the reader adds to a chapter: hear it read, the story that quotes it, and the sources outside the Bible.
// Loaded after the reader in read.html and uses its helpers (r, q, show, find, esc).
(() => {
  const TOLD = ['2.19', '31.1', '31.4'];   // Leviticus 19, Jonah 1 and 4: the chapters "Around the fire" quotes
  const talk = window.speechSynthesis;
  let witnesses = [], turn = 0;
  fetch('v/witnesses.json').then(x => x.ok ? x.json() : []).then(x => { witnesses = x; }).catch(() => {});

  const button = () => document.getElementById('hear');
  function hush() {
    turn++;
    if (talk) talk.cancel();
    r.querySelectorAll('.say').forEach(p => p.classList.remove('say'));
    if (button()) button().textContent = 'Listen';
  }
  function read(verses, i, mine) {
    if (mine !== turn) return;
    r.querySelectorAll('.say').forEach(p => p.classList.remove('say'));
    if (i >= verses.length) return hush();
    const p = verses[i], words = p.cloneNode(true);
    words.querySelector('sup').remove();
    p.classList.add('say');
    const box = p.getBoundingClientRect();
    if (box.top < 80 || box.bottom > innerHeight) scrollBy({ top: box.top - innerHeight / 3, behavior: 'smooth' });
    const u = new SpeechSynthesisUtterance(words.textContent);
    u.lang = 'en'; u.rate = 0.95;
    u.onend = () => read(verses, i + 1, mine);
    u.onerror = () => { if (mine === turn) hush(); };
    talk.speak(u);
  }
  function add() {
    hush();
    const title = document.getElementById('title'), at = title && find(q.value);
    if (!at) return;
    const row = document.createElement('div');
    row.className = 'ex';
    if (talk) row.innerHTML = '<button type="button" id="hear">Listen</button>';
    if (TOLD.includes(at.b + '.' + at.c)) row.innerHTML += '<a href="/#fire">Watch the story</a>';
    title.closest('h1').after(row);
  }

  const plain = show;
  show = ref => { plain(ref); add(); };
  if (document.getElementById('title')) add();
  addEventListener('pagehide', hush);
  r.addEventListener('click', e => {
    if (e.target.id === 'hear') {
      if (e.target.textContent === 'Stop') return hush();
      hush();
      e.target.textContent = 'Stop';
      const from = r.querySelector('.flash'), all = [...r.querySelectorAll('p[id^=v]')];
      return read(from ? all.slice(all.indexOf(from)) : all, 0, turn);
    }
    const verse = e.target.closest('a.vl'), open = verse && verse.parentElement.nextElementSibling;
    if (!open || !open.classList.contains('xr')) return;
    for (const w of witnesses.filter(w => w.refs.includes(verse.dataset.k)))
      open.insertAdjacentHTML('beforeend', '<p class="wit"><b>' + esc(w.source) + '</b> ' + esc(w.note) + '<small>' + esc(w.kind) + ', ' + esc(w.date) + '. Outside the Bible.</small></p>');
  });
})();
