<img src="icon.svg" width="80" height="80" alt="Elah icon">

![version](https://img.shields.io/badge/version-3.0.0-1745a8) ![license](https://img.shields.io/badge/license-Apache_2.0-1745a8)

A Bible you can see. Every cross reference is one map of arcs, and Doré's engravings sit at the verses he drew. iPhone, iPad, Mac and the web.

No account needed, no ads, no tracking.

<p>
<img src="docs/screenshots/read.gif" width="360" alt="1 Samuel 17: a verse opens its cross references, gets a highlight, and leads to another chapter">
<img src="docs/screenshots/map.gif" width="360" alt="The Map in dark mode: arcs light up chapter by chapter, then zoom in">
</p>

Live at [elah.jaybulb.com](https://elah.jaybulb.com).

## Features

Any book, chapter or range: `Psalm 23`, `John 3:16`, `1 Samuel 17:45-47`. Tap a verse to see where it points. Highlight it, bookmark it, add a note, or share it as a card. Search every word, follow a reading plan, or have a chapter read aloud. Light and dark follow your system.

Nine public domain Bibles: King James, Berean Standard, American Standard, New Heart, Young's, Darby, Webster, Basic English and Geneva. The apps carry them offline. The menus speak English or Spanish; the Bible text stays in English.

On the web you can sign in, with Apple, Google or your email, to keep highlights, bookmarks, notes and your reading plan in every browser.

The web version is free. Reading is free in the apps too, and Elah Pro adds the cross references, the Map and more Bibles.

## Run it

```sh
open landing/index.html
cd app && xcodegen generate && open Bible.xcodeproj
./deploy.sh   # copies the brand files into landing/ and deploys the Worker
node scripts/readme_gifs.mjs <node_modules/playwright-core>   # films the two GIFs above from the live web app
node scripts/test_account.mjs <node_modules/playwright-core>   # sign-in and sync, end to end, needs ../jaybulb-api
python3 scripts/train_llm.py "1 Samuel 17"   # experiment, needs torch: trains a tiny language model on the KJV and prints what it writes
```

[Roadmap](docs/roadmap.md) · [Whitepaper](WHITEPAPER.md) · [Brand kit](brand/BRAND.md)

KJV text from [thiagobodruk/bible](https://github.com/thiagobodruk/bible) (MIT), public domain.
