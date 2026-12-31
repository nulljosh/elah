// Films the live web app into the two README GIFs. Needs ffmpeg, Chrome and any installed playwright-core:
//   node scripts/readme_gifs.mjs <path to node_modules/playwright-core> [url]
import { createRequire } from 'node:module';
import { execFileSync } from 'node:child_process';
import { mkdtempSync, rmSync, statSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, resolve } from 'node:path';

const { chromium } = createRequire(import.meta.url)(resolve(process.argv[2]));
const site = process.argv[3] || 'https://elah.jaybulb.com';
const out = resolve(import.meta.dirname, '../docs/screenshots');
const FPS = 12;
const browser = await chromium.launch({ channel: 'chrome' });

async function film(name, colorScheme, path, act) {
  const dir = mkdtempSync(join(tmpdir(), 'elah-'));
  const page = await browser.newPage({ viewport: { width: 390, height: 780 }, deviceScaleFactor: 2, colorScheme, hasTouch: true });
  await page.goto(site + path, { waitUntil: 'networkidle' });
  let n = 0;
  // One picture per frame, so the speed is the same however slow the Mac is.
  const hold = async (seconds = 0) => {
    for (let i = 0; i < Math.max(1, Math.round(seconds * FPS)); i++) await page.screenshot({ path: join(dir, String(n++).padStart(4, '0') + '.png') });
  };
  const scroll = async (to, seconds) => {
    const from = await page.evaluate(() => scrollY), steps = Math.round(seconds * FPS);
    for (let i = 1; i <= steps; i++) {
      const t = i / steps, e = t * t * (3 - 2 * t);
      await page.evaluate(y => scrollTo(0, y), from + (to - from) * e);
      await hold();
    }
  };
  await act(page, hold, scroll);
  const file = join(out, name + '.gif');
  execFileSync('ffmpeg', ['-v', 'error', '-y', '-framerate', String(FPS), '-i', join(dir, '%04d.png'), '-vf',
    'scale=540:-1:flags=lanczos,split[a][b];[a]palettegen=stats_mode=diff[p];[b][p]paletteuse=dither=bayer:bayer_scale=4:diff_mode=rectangle', file]);
  rmSync(dir, { recursive: true });
  await page.close();
  console.log(name, n, 'frames', Math.round(statSync(file).size / 1024), 'KB');
}

// Read: open a verse, see its cross references, highlight it, follow one.
await film('read', 'light', '/read?q=1+Samuel+17', async (page, hold, scroll) => {
  await hold(1);
  const verse = page.locator('#v4');
  const y = await verse.evaluate(e => e.getBoundingClientRect().top + scrollY - 260);
  await scroll(Math.max(0, y), 0.8);
  await verse.locator('a.vl').click();
  await hold(1.2);
  await page.locator('.act [data-hl="0"]').click();
  await hold(1.2);
  await page.locator('.xr [data-go]').first().click();
  await hold(1.6);
});

// Map: drag along the chapters, then zoom in.
await film('map', 'dark', '/read?tab=map', async (page, hold) => {
  await page.locator('#reached h2').waitFor();
  await page.locator('#at').evaluate(s => { s.value = 0; s.oninput(); });
  await hold(0.6);
  const slider = page.locator('#at'), last = +(await slider.getAttribute('max'));
  const from = 0, steps = 5 * FPS;   // Genesis 1 across to the Gospels
  for (let i = 1; i <= steps; i++) {
    const t = i / steps, e = t * t * (3 - 2 * t);
    await slider.evaluate((s, x) => { s.value = x; s.oninput(); }, Math.round(from + (last * 0.86 - from) * e));
    await hold();
  }
  await hold(0.8);
  await page.locator('#closer').click();
  await hold(1.4);
});
await browser.close();
