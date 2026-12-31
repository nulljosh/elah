// Sign-in and sync, end to end: the real page in Chrome against the real jaybulb-api code on an in-memory database.
// Nothing reaches the live API. Needs Chrome, ../jaybulb-api, ../atlin and any installed playwright-core:
//   ./deploy.sh --copy-only && node scripts/test_account.mjs <path to node_modules/playwright-core> [folder for pictures]
import assert from 'node:assert/strict';
import { createRequire } from 'node:module';
import { DatabaseSync } from 'node:sqlite';
import { readFileSync, existsSync } from 'node:fs';
import { join, resolve } from 'node:path';
import { createHash } from 'node:crypto';

const root = resolve(import.meta.dirname, '..'), api = resolve(root, '../jaybulb-api'), pics = process.argv[3];
const { chromium } = createRequire(import.meta.url)(resolve(process.argv[2]));
const worker = (await import(api + '/src/index.js')).default, schema = (await import(api + '/test/schema.mjs')).default;
const ok = n => console.log('ok  ', n);

// ---- the API
const db = new DatabaseSync(':memory:'); db.exec('PRAGMA foreign_keys=ON'); db.exec(schema);
const prepare = (sql, args = []) => ({ bind: (...a) => prepare(sql, a), first: async () => db.prepare(sql).get(...args) ?? null, all: async () => ({ results: db.prepare(sql).all(...args) }), run: async () => ({ meta: { changes: db.prepare(sql).run(...args).changes } }) });
const mails = [], kv = { get: async () => null, put: async () => {}, delete: async () => {}, list: async () => ({ keys: [], list_complete: true }) };
const env = { DB: { prepare, batch: async l => { const o = []; for (const s of l) o.push(await s.all()); return o; } }, AUTHMAIL: { fetch: async (u, o) => { mails.push(JSON.parse(o.body)); return new Response('{}'); } },
  BILLING: { fetch: async () => new Response('{"ok":true,"subscriptions":[]}') }, FILES: kv, DOSE_KV: kv, JWT_SECRET: 'test', INTERNAL_SECRET: 'x', ALLOWED_ORIGIN_SUFFIX: '.jaybulb.com', APPLE_AUDIENCES: 'com.heyitsmejosh.websignin', GOOGLE_AUDIENCES: '337798947774-he7noqsqk3epo00ic06ibpom75p3tr3h.apps.googleusercontent.com' };
const ctx = { waitUntil() {} };
// Apple's signing key, ours for the test
const pair = await crypto.subtle.generateKey({ name: 'RSASSA-PKCS1-v1_5', modulusLength: 2048, publicExponent: new Uint8Array([1, 0, 1]), hash: 'SHA-256' }, true, ['sign', 'verify']);
const jwk = { ...(await crypto.subtle.exportKey('jwk', pair.publicKey)), kid: 'k' }, real = globalThis.fetch;
globalThis.fetch = async (u, o) => ['https://appleid.apple.com/auth/keys', 'https://www.googleapis.com/oauth2/v3/certs'].includes(String(u)) ? Response.json({ keys: [jwk] }) : real(u, o);
const b64 = x => Buffer.from(x).toString('base64url');
async function appleToken(nonce, sub, email, who = { iss: 'https://appleid.apple.com', aud: 'com.heyitsmejosh.websignin' }) {
  const p = b64(JSON.stringify({ alg: 'RS256', kid: 'k' })) + '.' + b64(JSON.stringify({ ...who, exp: Date.now() / 1000 + 600, sub, email, email_verified: true, nonce }));
  return p + '.' + b64(new Uint8Array(await crypto.subtle.sign('RSASSA-PKCS1-v1_5', pair.privateKey, Buffer.from(p))));
}
const rows = () => db.prepare("SELECT kind,id,data,deleted FROM items WHERE app='elah' ORDER BY kind,id").all().map(r => ({ ...r }));

// ---- a device: its own storage, the page from landing/, the API above
const browser = await chromium.launch({ channel: 'chrome' });
const TYPES = { html: 'text/html', js: 'text/javascript', css: 'text/css', json: 'application/json', svg: 'image/svg+xml', png: 'image/png', woff2: 'font/woff2' };
let offline = false, closePopup = false;
async function device({ width = 393, height = 760, colorScheme = 'light', apple = ['apple-1', 'ann@example.com'] } = {}) {
  const c = await browser.newContext({ viewport: { width, height }, colorScheme }), errors = [], calls = [];
  await c.route('**/*', async route => {
    const q = route.request(), u = new URL(q.url());
    if (u.host === 'elah.jaybulb.com') {
      let f = join(root, 'landing', u.pathname === '/' ? 'index.html' : u.pathname); if (!existsSync(f)) f += '.html';
      return existsSync(f) ? route.fulfill({ body: readFileSync(f), contentType: TYPES[f.split('.').pop()] }) : route.fulfill({ status: 404 });
    }
    if (u.host === 'api.jaybulb.com') {
      calls.push(u.pathname);
      if (offline) return route.abort();
      const body = q.postDataBuffer(), r = await worker.fetch(new Request(q.url(), { method: q.method(), headers: q.headers(), body: ['GET', 'HEAD'].includes(q.method()) ? undefined : body }), env, ctx);
      return route.fulfill({ status: r.status, headers: Object.fromEntries(r.headers), body: Buffer.from(await r.arrayBuffer()) });
    }
    if (u.host === 'appleid.cdn-apple.com') return route.fulfill({ contentType: 'text/javascript', body: 'window.AppleID={auth:{init(c){this.c=c},signIn(){return appleSheet(this.c)}}}' });
    if (u.host === 'atlin.jaybulb.com') return route.fulfill({ contentType: 'text/html', body: readFileSync(resolve(root, '../atlin/public/google.html')) });
    if (u.pathname === '/gsi/client') return route.fulfill({ contentType: 'text/javascript', body: 'window.google={accounts:{id:{initialize(c){this.c=c},renderButton(el){const b=document.createElement("button");b.type="button";b.textContent="Google";b.onclick=async()=>this.c.callback({credential:await googleNode(this.c.client_id,this.c.nonce)});el.append(b)}}}}' });
    return route.abort();
  });
  await c.exposeFunction('googleNode', (aud, nonce) => appleToken(nonce, 'google-1', 'ann@example.com', { iss: 'https://accounts.google.com', aud }));
  await c.exposeFunction('appleSheetNode', async conf => closePopup ? null : { conf, token: await appleToken(conf.nonce, ...apple) });
  await c.addInitScript(() => { window.appleSheet = async conf => { const r = await appleSheetNode(conf); if (!r) throw { error: 'popup_closed_by_user' }; window.appleConf = r.conf; return { authorization: { id_token: r.token }, user: { name: { firstName: 'Ann', lastName: 'Lee' } } }; }; });
  const p = await c.newPage();
  p.on('pageerror', e => errors.push(e.message));
  p.on('dialog', d => d.accept());
  const said = t => p.waitForFunction(t => document.getElementById('said').textContent.includes(t), t, { timeout: 8000 });
  const d = { p, c, errors, calls, said,
    open: async (path = '/read?q=Psalms+23') => { await p.goto('https://elah.jaybulb.com' + path); await p.waitForFunction(() => bible.length > 0); },
    store: () => p.evaluate(() => ({ highlights: JSON.parse(localStorage.highlights || '{}'), bookmarks: JSON.parse(localStorage.bookmarks || '[]'), notes: JSON.parse(localStorage.notes || '{}'), plan: localStorage.plan || '', done: localStorage.planDone || '' })),
    set: (k, x) => p.evaluate(([k, x]) => keep(k, typeof x === 'string' ? x : JSON.stringify(x)), [k, x]),
    sync: () => p.evaluate(() => Account.sync()),
    apple: async () => { if (!await p.locator('#account').evaluate(e => e.open)) await p.click('#acct'); await p.locator('#apple:not([disabled])').click(); await said('Everything is saved'); },
    shot: async n => { if (pics) await p.screenshot({ path: join(pics, n + '.png') }); } };
  return d;
}
const V = '18.23.';   // Psalm 23

// 1. Signed out: nothing is sent, nothing of Apple's or ours loads
const a = await device(); await a.open();
await a.p.click('#v1 sup'); await a.p.click('.act [data-hl="1"]'); await a.p.click('.act [data-a=bm]');
await a.p.waitForTimeout(1300);
assert.deepEqual(a.calls, []); assert.deepEqual((await a.store()).highlights, { [V + 1]: 1 }); ok('signed out, marks work and nothing is sent');

// 2. Closing Apple's window is not an error, and the button still works after
await a.p.click('#acct'); await a.p.locator('#apple:not([disabled])').waitFor(); await a.shot('sheet-light');
closePopup = true; await a.p.click('#apple'); await a.p.waitForTimeout(400); assert.equal(await a.p.textContent('#said'), ''); closePopup = false; ok('closing the Apple window says nothing');
await a.apple(); await a.shot('signed-in');
const conf = await a.p.evaluate(() => appleConf);
assert.equal(conf.redirectURI, 'https://elah.jaybulb.com/read'); assert.match(conf.nonce, /^[0-9a-f]{64}$/);
assert.match(await a.p.textContent('#who'), /ann@example.com/);
assert.deepEqual(rows().map(r => r.kind + r.id), ['bookmark' + V + 1, 'highlight' + V + 1]); ok('Sign in with Apple, and marks made before it go up');
{ // the same token without its nonce, as a thief would send it
  const n = createHash('sha256').update('secret').digest('hex'), t = await appleToken(n, 'apple-1', 'ann@example.com');
  const go = nonce => worker.fetch(new Request('https://api.jaybulb.com/auth/token?grant_type=id_token', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ provider: 'apple', id_token: t, nonce }) }), env, ctx).then(r => r.status);
  assert.equal(await go(), 401); assert.equal(await go('wrong'), 401); assert.equal(await go('secret'), 200); ok('a stolen Apple token is refused');
}

{ // Google, with the same address, is the same account
  const g = await device(); await g.open(); await g.p.click('#acct'); await g.p.locator('#google.on').waitFor();
  await g.p.evaluate(() => postMessage({ google: 'not from Google' }, '*')); await g.p.waitForTimeout(200); assert.equal(await g.p.textContent('#said'), '');   // only the frame is listened to
  await g.p.frameLocator('#google iframe').locator('button').click(); await g.said('Everything is saved');
  assert.deepEqual((await g.store()).highlights, { [V + 1]: 1 }); assert.equal(db.prepare('SELECT count(*) n FROM auth_users').get().n, 1); assert.deepEqual(g.errors, []); await g.c.close(); ok('Sign in with Google opens the same account');
}

// 3. A second device gets them, on the page, without a reload; edits and removals travel both ways
const b = await device({ width: 1100, colorScheme: 'dark' }); await b.open(); await b.p.click('#acct'); await b.p.locator('#apple:not([disabled])').waitFor(); await b.shot('sheet-dark'); await b.apple();
assert.deepEqual((await b.store()).highlights, { [V + 1]: 1 }); assert.equal(await b.p.locator('#v1.hl1 .mk').count(), 1); ok('a second device shows them at once');
await b.p.click('[data-x] >> visible=true'); await b.p.click('#v1 sup'); await b.p.click('.act [data-a=bm]'); await b.p.click('.act [data-a=note]'); await b.p.fill('textarea', 'He leads.'); await b.p.click('dialog[open] .go');
await b.p.waitForTimeout(1500);   // saves by itself
await a.sync();
assert.deepEqual(await a.store(), { highlights: { [V + 1]: 1 }, bookmarks: [], notes: { [V + 1]: 'He leads.' }, plan: '', done: '' }); ok('a note and a removed bookmark reach the first device, with no button pressed');

// 4. Both change the same things while apart
await a.set('notes', { [V + 1]: 'From the phone.' }); await b.set('notes', { [V + 1]: 'From the Mac.' });
await a.set('plan', 'psalms'); await a.set('planDone', '0,1'); await a.sync(); await b.set('plan', 'psalms'); await b.set('planDone', '0,2'); await b.sync(); await a.sync();
const [sa, sb] = [await a.store(), await b.store()];
assert.deepEqual(sa, sb); assert.match(sa.notes[V + 1], /From the phone\.[^]*From the Mac\./); assert.equal(sa.done, '0,1,2'); ok('two notes on one verse are both kept, days read add up, and both devices agree');
await b.set('notes', {}); await a.set('notes', { [V + 1]: 'Rewritten.' }); await a.sync(); await b.sync(); assert.equal((await b.store()).notes[V + 1], 'Rewritten.'); ok('a note edited here and deleted there survives');

// 5. No internet, then back
offline = true; await a.set('bookmarks', [V + 4]); assert.equal(await a.sync(), false); await a.said('sync later'); assert.deepEqual((await a.store()).bookmarks, [V + 4]);
offline = false; assert.equal(await a.sync(), true); await b.sync(); assert.deepEqual((await b.store()).bookmarks, [V + 4]); ok('offline keeps marks, and they go up later');

// 6. A lot, and one thing too long
const many = Object.fromEntries(Array.from({ length: 1200 }, (_, i) => ['0.' + (i % 50 + 1) + '.' + i, i % 4]));
await a.set('highlights', many); await a.set('notes', { [V + 1]: 'Rewritten.', [V + 2]: 'x'.repeat(9000) }); await a.sync(); await a.said('too long');
await b.sync(); assert.equal(Object.keys((await b.store()).highlights).length, 1200); assert.equal((await b.store()).notes[V + 2], undefined); assert.equal((await a.store()).notes[V + 2].length, 9000); ok('1,200 highlights sync, and an oversized note stays put and blocks nothing');

// 7. A reload keeps the session; Saved redraws; sign out takes the account's marks along and leaves the unsaved one
await a.open('/read?tab=saved'); await a.p.locator('#acct.on').waitFor(); ok('still signed in after a reload');
await a.p.click('#acct'); await a.said(''); await a.p.click('#out'); await a.said('Signed out');
const left = await a.store(); assert.deepEqual(left.highlights, {}); assert.deepEqual(Object.keys(left.notes), [V + 2]); assert.equal(await a.p.evaluate(() => localStorage['sb-spark-auth-token'] || ''), ''); assert.equal(await a.p.locator('#acct.on').count(), 0); ok('signing out clears the account from the browser, not the unsaved note');

// 8. Someone else on the first person's browser, by email
await b.p.evaluate(() => localStorage.removeItem('sb-spark-auth-token')); await b.open('/read?account');
await b.p.fill('[name=email]', 'bo@example.com'); await b.p.fill('[name=password]', 'correct horse battery'); await b.p.click('#create'); await b.said('Check your email');
const wait = async () => { for (let i = 0; i < 40 && await b.p.textContent('#said') === 'Check your email for a link, then sign in here.'; i++) await b.p.waitForTimeout(100); return b.p.textContent('#said'); };
await b.p.click('#account .go'); assert.match(await wait(), /not confirmed/i); ok('an unconfirmed email cannot sign in, and says why');
const link = new URL(mails.at(-1).link), done = await worker.fetch(new Request(link), env, ctx); assert.equal(done.headers.get('location'), 'https://elah.jaybulb.com/read?account');
await b.p.fill('[name=password]', 'wrong wrong wrong'); await b.p.click('#account .go'); await b.said('Invalid login'); await b.shot('error');
await b.p.fill('[name=password]', 'correct horse battery'); await b.p.click('#account .go'); await b.said('Everything is saved');
assert.deepEqual((await b.store()).highlights, {}); assert.deepEqual((await b.store()).notes, {});
const bo = db.prepare("SELECT id FROM auth_users WHERE email='bo@example.com'").get().id; assert.equal(db.prepare('SELECT count(*) n FROM items WHERE user_id=?').get(bo).n, 0); ok('a second person gets none of the first one\'s marks');

// 9. Forgot password, back through the mailed link
await b.p.click('#out'); await b.said('Signed out'); await b.p.fill('[name=email]', 'bo@example.com'); await b.p.click('#forgot'); await b.said('reset link');
await b.p.goto(mails.at(-1).link); await b.p.waitForFunction(() => document.querySelector('#acctTitle').textContent === 'New password'); await b.shot('reset');
await b.p.fill('[name=password]', 'a brand new password'); await b.p.click('#account .go'); await b.said('Everything is saved'); assert.match(await b.p.textContent('#who'), /bo@example.com/); assert.ok(!b.p.url().includes('recovery_token')); ok('a forgotten password can be reset');

// 10. Delete the account
await b.set('bookmarks', [V + 6]); await b.sync(); await b.p.click('#gone'); await b.said('deleted');
assert.equal(db.prepare('SELECT count(*) n FROM auth_users WHERE id=?').get(bo).n, 0); assert.equal(db.prepare('SELECT count(*) n FROM items WHERE user_id=?').get(bo).n, 0); assert.deepEqual((await b.store()).bookmarks, [V + 6]); ok('deleting the account wipes the server and leaves this browser its marks');

// 11. The landing page's demo has no account button and asks for nothing
const d = await device(); await d.open('/read?tab=map&demo'); assert.equal(await d.p.locator('#acct').count(), 0); assert.deepEqual(d.calls, []);
const phone = await device({ width: 320, height: 600 }); await phone.open(); await phone.p.click('#acct'); await phone.p.locator('#apple:not([disabled])').waitFor(); await phone.shot('small');
assert.ok(await phone.p.evaluate(() => document.documentElement.scrollWidth <= innerWidth)); ok('the demo stays plain, and a small phone fits');
for (const x of [a, b, d, phone]) assert.deepEqual(x.errors, []); ok('no page errors');
await browser.close();
