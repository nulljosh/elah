// Tap a verse: highlight, bookmark, note, copy or share it, kept in this browser under the same names as
// app/Sources/Marks.swift. Also the reading settings. Loaded after the reader in read.html and uses its helpers.
const Marks = (() => {
  const COLOURS = ['Yellow', 'Green', 'Blue', 'Pink'];
  const get = (k, none) => { try { return JSON.parse(store(k, '')) || none; } catch (e) { return none; } };
  const put = (k, x) => keep(k, JSON.stringify(x));
  const all = () => ({ highlights: get('highlights', {}), bookmarks: get('bookmarks', []), notes: get('notes', {}) });
  const words = k => { const [b, c, i] = key(k); return bible[b]?.chapters[c - 1]?.[i - 1]; };
  const icon = (label, d) => '<svg class="mk" role="img" aria-label="' + label + '" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5" stroke-linejoin="round"><path d="' + d + '"/></svg>';

  function decorate() {
    const at = document.getElementById('title') && find(q.value);
    if (!at) return;
    const m = all();
    for (const p of r.querySelectorAll('p[id^=v]')) {
      const k = at.b + '.' + at.c + '.' + p.id.slice(1);
      p.dataset.k = k;
      p.classList.remove('hl0', 'hl1', 'hl2', 'hl3');
      if (k in m.highlights) p.classList.add('hl' + m.highlights[k]);
      p.querySelectorAll('.mk').forEach(e => e.remove());
      if (m.bookmarks.includes(k)) p.insertAdjacentHTML('beforeend', icon('Bookmarked', 'M6 3h12v18l-6-4-6 4z'));
      if (m.notes[k]) p.insertAdjacentHTML('beforeend', icon('Has a note', 'M5 3h10l4 4v14H5zM9 11h6M9 15h6'));
      if (!p.querySelector('a.vl')) p.tabIndex = 0;
    }
  }

  // The actions sit at the top of the verse's open panel, above its cross references.
  function panel(p) {
    const k = p.dataset.k, m = all();
    let box = p.nextElementSibling;
    if (!box || !box.classList.contains('xr')) { box = document.createElement('div'); box.className = 'xr'; p.after(box); }
    const b = (a, label) => '<button type="button" data-a="' + a + '">' + label + '</button>';
    box.insertAdjacentHTML('afterbegin', '<div class="act">'
      + COLOURS.map((n, i) => '<button type="button" class="sw sw' + i + '" data-hl="' + i + '" aria-label="Highlight ' + n + '" aria-pressed="' + (m.highlights[k] === i) + '"></button>').join('')
      + b('bm', m.bookmarks.includes(k) ? 'Remove bookmark' : 'Bookmark') + b('note', m.notes[k] ? 'Edit note' : 'Add note') + b('copy', 'Copy') + b('card', 'Share')
      + (m.notes[k] ? '<p class="mine">' + esc(m.notes[k]) + '</p>' : '') + '</div>');
  }
  function redraw(p, focus) {
    decorate();
    p.nextElementSibling.querySelector('.act').remove();
    panel(p);
    p.nextElementSibling.querySelector(focus)?.focus();
  }

  const dlg = document.createElement('dialog');
  dlg.setAttribute('aria-labelledby', 'nt');
  dlg.innerHTML = '<div class="dh"><h2 id="nt"></h2><button type="button" data-x>Cancel</button></div><form class="db"><textarea rows="6" aria-label="Note"></textarea><button class="go">Save</button></form>';
  document.body.append(dlg);
  dlg.onclick = e => { if (e.target === dlg || e.target.closest('[data-x]')) dlg.close(); };
  function note(p) {
    const k = p.dataset.k, area = dlg.querySelector('textarea');
    dlg.querySelector('h2').textContent = cite(key(k));
    area.value = all().notes[k] || '';
    dlg.querySelector('form').onsubmit = e => {
      e.preventDefault();
      const notes = all().notes, t = area.value.trim();
      if (t) notes[k] = t; else delete notes[k];
      put('notes', notes); dlg.close(); redraw(p, '[data-a=note]');
    };
    dlg.showModal();
  }

  // The square card of app/Sources/VerseImage.swift: white serif on the icon's navy, under its arcs.
  const arcs = new Image(); arcs.src = 'mark.svg';
  async function card(text, ref) {
    const c = document.createElement('canvas'); c.width = c.height = 1080;
    const g = c.getContext('2d'), navy = g.createLinearGradient(0, 0, 0, 1080);
    navy.addColorStop(0, '#14254f'); navy.addColorStop(1, '#070f24');
    g.fillStyle = navy; g.fillRect(0, 0, 1080, 1080);
    await arcs.decode().catch(() => {});
    g.drawImage(arcs, 78, 56, 150, 150);
    let size = 64, lines;
    const wrap = () => {
      g.font = size + 'px ui-serif, "New York", Georgia, serif';
      lines = [''];
      for (const w of text.split(' ')) {
        const last = lines[lines.length - 1], next = last ? last + ' ' + w : w;
        if (last && g.measureText(next).width > 888) lines.push(w); else lines[lines.length - 1] = next;
      }
    };
    for (wrap(); lines.length * size * 1.3 > 620 && size > 24; wrap()) size -= 2;
    g.fillStyle = '#fff'; g.textBaseline = 'top';
    lines.forEach((l, i) => g.fillText(l, 96, 264 + i * size * 1.3));
    g.font = '600 40px -apple-system, system-ui, sans-serif'; g.globalAlpha = 0.85; g.fillText(ref, 96, 944);
    const blob = await new Promise(done => c.toBlob(done, 'image/png'));
    const file = new File([blob], ref.replace(/\W+/g, '-') + '.png', { type: 'image/png' });
    if (navigator.canShare?.({ files: [file] })) return navigator.share({ files: [file] }).catch(() => {});
    const a = document.createElement('a');
    a.href = URL.createObjectURL(blob); a.download = file.name; a.click();
    setTimeout(() => URL.revokeObjectURL(a.href), 1000);
  }

  r.addEventListener('click', e => {
    const b = e.target.closest('.act button');
    if (b) {
      const p = b.closest('.xr').previousElementSibling, k = p.dataset.k, m = all();
      if (b.dataset.hl) {
        if (m.highlights[k] === +b.dataset.hl) delete m.highlights[k]; else m.highlights[k] = +b.dataset.hl;
        put('highlights', m.highlights);
        return redraw(p, '[data-hl="' + b.dataset.hl + '"]');
      }
      if (b.dataset.a === 'bm') { put('bookmarks', m.bookmarks.includes(k) ? m.bookmarks.filter(x => x !== k) : [...m.bookmarks, k].sort()); return redraw(p, '[data-a=bm]'); }
      if (b.dataset.a === 'note') return note(p);
      if (b.dataset.a === 'copy') return navigator.clipboard.writeText(words(k) + '\n' + cite(key(k)) + ' ' + v.value).then(() => { b.textContent = 'Copied'; });
      return card(words(k), cite(key(k)) + ' ' + v.value);
    }
    const p = e.target.closest('p[data-k]');
    if (!p || String(getSelection())) return;
    const box = p.nextElementSibling?.classList.contains('xr') ? p.nextElementSibling : null;
    if (e.target.closest('a.vl')) { if (box) panel(p); return; }   // the reader itself opened or closed the links
    if (box) return box.remove();
    r.querySelectorAll('.xr').forEach(n => n.remove());
    panel(p);
  });
  r.addEventListener('keydown', e => { if (e.key === 'Enter' && e.target.matches('p[data-k]')) e.target.click(); });

  // Reading settings, added to the Colours dialog: size, typeface, line spacing, linked verses.
  const radios = (name, list, on) => '<div class="seg">' + list.map(([x, label]) => '<label><input type="radio" name="' + name + '" value="' + x + '"' + (x === on ? ' checked' : '') + '><span>' + label + '</span></label>').join('') + '</div>';
  const settings = document.createElement('div');
  settings.innerHTML = '<h3>Text size</h3><input type="range" id="fs" min="15" max="30" aria-label="Text size" value="' + store('textSize', '19') + '">'
    + '<h3>Typeface</h3>' + radios('serif', [['0', 'Sans'], ['1', 'Serif']], store('serif', '0'))
    + '<h3>Line spacing</h3>' + radios('spacing', [['1.4', 'Tight'], ['1.58', 'Normal'], ['1.85', 'Loose']], store('spacing', '1.58'))
    + '<h3>Linked verses</h3>' + radios('links', [['1', 'On'], ['0', 'Off']], store('links', '1'));
  cols.querySelector('.db').prepend(settings);
  function apply() {
    r.style.setProperty('--fs', store('textSize', '19') + 'px');
    r.style.setProperty('--lh', store('spacing', '1.58'));
    r.classList.toggle('serif', store('serif', '0') === '1');
    r.classList.toggle('plain', store('links', '1') === '0');
  }
  settings.addEventListener('input', e => { keep(e.target.id === 'fs' ? 'textSize' : e.target.name, e.target.value); apply(); });
  apply();

  const plain = show;
  show = ref => { plain(ref); decorate(); };
  return { all, card, words, decorate };
})();
