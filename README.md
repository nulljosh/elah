<img src="icon.svg" width="80" height="80" alt="Elah icon">

![version](https://img.shields.io/badge/version-1.3.0-1745a8) ![license](https://img.shields.io/badge/license-Apache_2.0-1745a8)

Read the King James Bible on your iPhone, iPad and Mac. The app opens on the Map, every cross reference drawn as arcs, and any verse with cross references can show its chapter there.

No account, no ads, no tracking. One page and a search box. Type any passage and read it in the King James, the same public domain text the app carries. One button takes you back to 1 Samuel 17.

<p>
<img src="docs/screenshots/light.png" width="360" alt="1 Samuel 17 in the NIV, light">
<img src="docs/screenshots/dark.png" width="360" alt="1 Samuel 17 in the NIV, dark">
</p>

Live at [elah.jaybulb.com](https://elah.jaybulb.com).

## Features

Any book, chapter or range: `Psalm 23`, `John 3:16`, `1 Samuel 17:45-47`. The King James. The Map as the first tab in the app. Light and dark that follow your system.

There's a native app too, for iPhone, iPad and Mac. The King James is built in and works offline. Highlight, bookmark and add notes to any verse, search the whole Bible, read the verse of the day, or have a chapter read aloud. The app's menus and buttons follow your device in English or Spanish; the Bible text stays in English.

## Run it

```sh
open landing/index.html
cd app && xcodegen generate && open Bible.xcodeproj
./deploy.sh   # copies the brand files into landing/ and deploys the Worker
python3 scripts/train_llm.py "1 Samuel 17"   # experiment, needs torch: trains a tiny language model on the KJV and prints what it writes
```

[Roadmap](docs/roadmap.md) · [Whitepaper](WHITEPAPER.md) · [Brand kit](brand/BRAND.md)

KJV text from [thiagobodruk/bible](https://github.com/thiagobodruk/bible) (MIT), public domain.
