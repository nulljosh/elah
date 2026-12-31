// Signing in is optional and only does one thing: it keeps highlights, bookmarks, notes and the reading plan the same in
// every browser. Signed out, nothing leaves the browser. The login is the one every jaybulb.com app shares (jaybulb-api),
// and the saved things go in its `items` table. Loaded last in read.html; spark.js only loads for someone who signs in.
const Account = (() => {
  if (document.body.classList.contains('demo')) return {};
  const APPLE = 'com.heyitsmejosh.websignin';   // elah.jaybulb.com/read is registered on it: asc web service-ids domains
  const GOOGLE = 'https://atlin.jaybulb.com';
  const KINDS = ['highlight', 'bookmark', 'note', 'plan'];
  const $ = s => dlg.querySelector(s), json = (k, none) => { try { return JSON.parse(store(k, '')) || none; } catch (e) { return none; } };
  let sb, ready, user = null, busy = false, resetting = false;

  // ---- what this browser holds, as { "kind/id": data }
  function local() {
    const out = {};
    for (const [k, c] of Object.entries(json('highlights', {}))) out['highlight/' + k] = { colour: c };
    for (const k of json('bookmarks', [])) out['bookmark/' + k] = {};
    for (const [k, text] of Object.entries(json('notes', {}))) out['note/' + k] = { text };
    if (store('plan', '')) out['plan/current'] = { plan: store('plan', ''), done: store('planDone', '') };
    return out;
  }
  function write(all) {
    const of = kind => Object.entries(all).filter(([k]) => k.startsWith(kind + '/')).map(([k, d]) => [k.slice(kind.length + 1), d]);
    const put = (k, x) => { try { localStorage.setItem(k, x); } catch (e) { /* full or blocked: the account still has it */ } };
    put('highlights', JSON.stringify(Object.fromEntries(of('highlight').map(([k, d]) => [k, d.colour]))));
    put('bookmarks', JSON.stringify(of('bookmark').map(([k]) => k).sort()));
    put('notes', JSON.stringify(Object.fromEntries(of('note').map(([k, d]) => [k, d.text]))));
    put('plan', all['plan/current']?.plan || ''); put('planDone', all['plan/current']?.done || '');
  }

  // ---- sync. `seen` is the last copy this browser and the account agreed on: { "kind/id": [seq, json or null if deleted] }
  const blank = uid => ({ uid, seq: 0, seen: {} });
  const same = (a, b) => (a ? JSON.stringify(a) : null) === (b ? JSON.stringify(b) : null);
  // Both sides changed the same thing. Words are never lost: notes are joined, days read are added up. Otherwise the newest tap here wins.
  function merge(kind, mine, theirs) {
    if (kind === 'note' && mine && theirs) {
      if (mine.text.includes(theirs.text)) return mine;
      return theirs.text.includes(mine.text) ? theirs : { text: theirs.text + '\n\n' + mine.text };
    }
    if (kind === 'note') return mine || theirs;
    if (kind === 'plan' && mine && theirs && mine.plan === theirs.plan) {
      const days = new Set((mine.done + ',' + theirs.done).split(',').filter(Boolean));
      return { plan: mine.plan, done: [...days].sort((a, b) => a - b).join(',') };
    }
    return mine;
  }
  function take(state, items) {
    const all = local(), before = JSON.stringify(all);
    for (const it of items) {
      if (!KINDS.includes(it.kind)) continue;
      const k = it.kind + '/' + it.id, [seq, last] = state.seen[k] || [0, null];
      if (it.seq <= seq) continue;
      const theirs = it.deleted ? null : it.data, touched = !same(all[k], last && JSON.parse(last));
      const now = touched && !same(all[k], theirs) ? merge(it.kind, all[k], theirs) : theirs;
      if (now) all[k] = now; else delete all[k];
      state.seen[k] = [it.seq, theirs && JSON.stringify(theirs)];
    }
    if (JSON.stringify(all) !== before) { write(all); redraw(); }
  }
  const ask = async (fn, args) => { const { data, error } = await sb.rpc(fn, { app: 'elah', ...args }); if (error) throw error; return data; };

  async function once() {
    let state = json('sync', null);
    if (state?.uid !== user.id) {
      if (state) forget(state);   // another person's marks leave with them, anything not saved yet stays
      state = blank(user.id);
    }
    const save = () => keep('sync', JSON.stringify(state));
    let note = 'Everything is saved to your account.';
    for (let more = true; more;) {
      const got = await ask('items_pull', { since: state.seq });
      take(state, got.items); state.seq = got.seq; more = got.more; save();
    }
    for (let round = 0; round < 4; round++) {
      const all = local(), send = [];
      for (const k of new Set([...Object.keys(all), ...Object.keys(state.seen)])) {
        const [seq, last] = state.seen[k] || [0, null], text = all[k] ? JSON.stringify(all[k]) : null;
        if (text === last) continue;
        if (text && text.length > 8000) { note = 'One note is too long to sync. It stays in this browser.'; continue; }
        const i = k.indexOf('/'), it = { kind: k.slice(0, i), id: k.slice(i + 1), base: seq };
        send.push(text ? { ...it, data: all[k] } : { ...it, deleted: true });
      }
      if (!send.length) break;
      let full = false;
      for (let at = 0; at < send.length;) {   // the server takes 500 things or 500,000 characters at once
        const part = [];
        for (let size = 0; at < send.length && part.length < 400 && size < 400000; at++) { part.push(send[at]); size += JSON.stringify(send[at]).length + 80; }
        const got = await ask('items_push', { items: part });
        const sent = Object.fromEntries(part.map(it => [it.kind + '/' + it.id, it.data ? JSON.stringify(it.data) : null]));
        for (const { kind, id, seq } of got.saved) state.seen[kind + '/' + id] = [seq, sent[kind + '/' + id]];
        take(state, got.conflicts); full ||= got.full; save();
      }
      if (full) { note = 'Your account is full. New marks stay in this browser.'; break; }
    }
    return note;
  }
  const alone = fn => (navigator.locks ? navigator.locks.request('elah-sync', fn) : fn());
  async function sync() {
    if (!user) return false;
    try { say(await alone(() => user && once()) || ''); return true; }
    catch (e) { say(e.status === 401 ? 'Please sign in again.' : 'Could not reach your account. Your marks are safe here and will sync later.'); return false; }
  }
  function forget(state) {
    const all = local();
    for (const [k, [, last]] of Object.entries(state.seen)) if (last && all[k] && JSON.stringify(all[k]) === last) delete all[k];
    write(all);
    try { localStorage.removeItem('sync'); } catch (e) { /* blocked */ }
    redraw();
  }
  let soon;
  addEventListener('kept', e => { if (user && ['highlights', 'bookmarks', 'notes', 'plan', 'planDone'].includes(e.detail)) { clearTimeout(soon); soon = setTimeout(sync, 1000); } });
  document.addEventListener('visibilitychange', () => { if (user) { clearTimeout(soon); sync(); } });
  addEventListener('online', () => sync());
  const redraw = () => { Marks.decorate(); Tabs.refresh(); };

  // ---- the button and its sheet
  const open = document.createElement('button');
  open.type = 'button'; open.id = 'acct'; open.title = 'Sign in';
  open.innerHTML = '<svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" aria-hidden="true"><circle cx="12" cy="8" r="4"/><path d="M4 21a8 8 0 0 1 16 0"/></svg>';
  document.querySelector('header').append(open);
  const dlg = document.createElement('dialog');
  dlg.id = 'account'; dlg.setAttribute('aria-labelledby', 'acctTitle');
  dlg.innerHTML = `<div class="dh"><h2 id="acctTitle">Sign in</h2><button type="button" data-x>Done</button></div><div class="db">
    <div id="signedOut">
      <p class="note">Keep your highlights, bookmarks, notes and reading plan on every browser you use. You never need an account to read.</p>
      <div id="social"><button type="button" id="apple"><svg width="17" height="20" viewBox="0 0 814 1000" fill="currentColor" aria-hidden="true"><path d="M788 341c-6 4-108 62-108 190 0 148 130 201 134 202-1 3-21 71-69 141-42 62-87 124-155 124s-85-40-163-40c-76 0-103 41-165 41s-105-57-155-127C49 790 1 663 1 541c0-194 126-297 250-297 66 0 121 43 163 43 39 0 101-46 176-46 28 0 131 3 198 100zM554 159c31-37 53-88 53-139 0-7-1-14-2-20-50 2-110 34-146 76-28 32-55 83-55 135 0 8 1 16 2 18 3 1 8 1 13 1 45 0 102-30 135-71z"/></svg>Sign in with Apple</button>
      <p class="via">Apple's window says Kernel, another of our apps. It is the same login.</p>
      <div id="google"></div>
      <p class="or">or use your email</p></div>
      <form><input type="email" name="email" aria-label="Email" placeholder="Email" autocomplete="username" required><input type="password" name="password" aria-label="Password" placeholder="Password" autocomplete="current-password" minlength="8" required>
      <button class="go">Sign in</button></form>
      <div class="row" id="other"><button type="button" id="create">Create account</button><button type="button" id="forgot">Forgot password</button></div>
    </div>
    <div id="signedIn" hidden><p>Signed in<span id="who"></span></p>
      <div class="row"><button type="button" id="out">Sign out</button><button type="button" id="gone">Delete account</button></div></div>
    <p class="note" id="said" role="status"></p></div>`;
  document.body.append(dlg);
  const say = t => { $('#said').textContent = t; };
  const form = $('form'), label = e => e?.message === 'Failed to fetch' || e?.status === 0 ? 'Could not connect. Check your internet and try again.' : e?.status === 429 ? 'Too many tries. Wait a minute, then try again.' : e?.message || 'Something went wrong. Try again.';
  function paint() {
    $('#signedOut').hidden = !!user; $('#signedIn').hidden = !user;
    $('#social').hidden = $('#other').hidden = form.email.hidden = form.email.disabled = resetting;
    $('.go').textContent = resetting ? 'Set new password' : 'Sign in';
    form.password.autocomplete = resetting ? 'new-password' : 'current-password'; form.password.placeholder = resetting ? 'New password' : 'Password';
    $('#acctTitle').textContent = user ? 'Account' : resetting ? 'New password' : 'Sign in';
    $('#who').textContent = user?.email ? ' as ' + user.email : '';
    open.title = user ? 'Account' : 'Sign in'; open.setAttribute('aria-label', open.title); open.classList.toggle('on', !!user);
  }
  const start = () => ready ||= import('./spark.js').then(m => {
    sb = m.createClient('https://api.jaybulb.com');
    sb.auth.onAuthStateChange((event, session) => {
      const was = user?.id;
      user = session?.user || null;
      if (event === 'PASSWORD_RECOVERY') { resetting = true; user = null; show(); }
      paint();
      if (user && user.id !== was) sync();
    });
  }).catch(e => { ready = null; throw e; });

  // Apple's script loads when the sheet opens, not on the click: Safari blocks a popup that waits for a download first.
  let raw;
  const loading = {}, script = src => loading[src] ||= new Promise((ok, no) => {
    const s = document.createElement('script');
    s.src = src; s.onload = ok; s.onerror = () => { delete loading[src]; s.remove(); no(); };
    document.head.append(s);
  });
  async function nonce() {   // they sign the hash, the API gets the original: a stolen token is no use without it
    const secret = crypto.randomUUID(), sum = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(secret));
    return [secret, [...new Uint8Array(sum)].map(b => b.toString(16).padStart(2, '0')).join('')];
  }
  // Google's button sits in a frame on atlin.jaybulb.com (public/google.html there), a site on the client's list. It posts the token back.
  let googleSecret;
  async function primeGoogle() {
    const [secret, hash] = await nonce(), f = document.createElement('iframe');
    googleSecret = secret;
    f.title = 'Sign in with Google'; f.allow = 'identity-credentials-get';
    f.src = `${GOOGLE}/google#nonce=${hash}${dark.matches ? '&dark=1' : ''}`;
    $('#google').replaceChildren(f);
  }
  addEventListener('message', e => {
    if (e.origin !== GOOGLE || e.source !== $('#google iframe')?.contentWindow || typeof e.data?.google !== 'string') return;
    if (e.data.google === 'ready') { $('#google').classList.add('on'); return; }   // no Google, no button: Apple and email are still there
    doing(async () => { say(''); must(await sb.auth.signInWithIdToken({ provider: 'google', token: e.data.google, nonce: googleSecret })); });
  });
  async function prime() {
    primeGoogle().catch(() => {});
    const [secret, hash] = await nonce();
    await script('https://appleid.cdn-apple.com/appleauth/static/jsapi/appleid/1/en_US/appleid.auth.js');
    raw = secret;
    AppleID.auth.init({ clientId: APPLE, scope: 'name email', redirectURI: location.origin + '/read', nonce: hash, usePopup: true });
    $('#apple').disabled = false;
  }
  const show = () => {
    paint(); say(''); if (!dlg.open) dlg.showModal();
    start().catch(() => say('Could not connect. Check your internet and try again.'));
    if (!user && !resetting) { $('#apple').disabled = true; prime().catch(() => say('Sign in with Apple did not load. You can use your email.')); }
  };
  open.onclick = show;
  dlg.onclick = e => { if (e.target === dlg || e.target.closest('[data-x]')) dlg.close(); };
  async function doing(fn) {   // one thing at a time, and always an answer
    if (busy) return;
    busy = true;
    try { await start(); await fn(); } catch (e) { say(label(e)); } finally { busy = false; }
  }
  const must = ({ data, error }) => { if (error) throw error; return data; };

  $('#apple').onclick = () => {
    if (busy) return;
    const asked = AppleID.auth.signIn(), mine = raw;   // straight from the click, so the popup is allowed
    say('');
    doing(async () => {
      let got;
      try { got = await asked; } catch (e) { say(/closed|cancel/.test(e?.error || '') ? '' : 'Apple did not finish signing you in. Try again.'); return; }
      const n = got.user?.name;
      must(await sb.auth.signInWithIdToken({ provider: 'apple', token: got.authorization.id_token, nonce: mine, full_name: n ? [n.firstName, n.lastName].filter(Boolean).join(' ') : undefined }));
    }).finally(() => { if (!user) prime().catch(() => {}); });
  };
  const back = () => location.origin + '/read?account';
  form.onsubmit = e => {
    e.preventDefault();
    doing(async () => {
      if (resetting) { must(await sb.auth.updateUser({ password: form.password.value })); resetting = false; paint(); }
      else must(await sb.auth.signInWithPassword({ email: form.email.value, password: form.password.value }));
      form.reset();
    });
  };
  $('#create').onclick = () => { if (form.reportValidity()) doing(async () => { must(await sb.auth.signUp({ email: form.email.value, password: form.password.value, options: { emailRedirectTo: back() } })); say('Check your email for a link, then sign in here.'); }); };
  $('#forgot').onclick = () => { if (form.email.reportValidity()) doing(async () => { must(await sb.auth.resetPasswordForEmail(form.email.value, { redirectTo: back() })); say('If that email has an account, a reset link is on its way.'); }); };
  $('#out').onclick = () => doing(async () => {
    clearTimeout(soon);
    const saved = await sync(), state = json('sync', null);
    await sb.auth.signOut();
    if (state) forget(state);
    say(saved ? 'Signed out. Your marks are in your account.' : 'Signed out. Marks that were not saved yet stay in this browser.');
    prime().catch(() => {});
  });
  $('#gone').onclick = () => {
    if (!confirm('Delete your account? This login is shared by every jaybulb.com app, so it deletes your account and everything saved in all of them, for good. The marks in this browser stay.')) return;
    doing(async () => {
      must(await sb.auth.deleteAccount());
      try { localStorage.removeItem('sync'); } catch (e) { /* blocked */ }
      say('Your account is deleted. The marks in this browser are still here.');
      prime().catch(() => {});
    });
  };

  paint();
  const params = new URLSearchParams(location.search);
  if (params.has('account')) show();
  else if (params.has('recovery_token') || store('sb-spark-auth-token', '')) start().catch(() => {});
  return { sync };
})();
