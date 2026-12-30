# Elah (repo and folder were bible)

One page that opens on 1 Timothy 2:12 and reads any passage in the King James. A search box drives it. There is no build step and no dependency.

- The web reader is `landing/read.html`. It loads `kjv.json` (copied from `app/Sources/Resources/` by `deploy.sh`, gitignored in `landing/`) and renders the passage as text. References: `Book`, `Book 3`, `Book 3:16`, `Book 3:16-18`, book names match by prefix.
- Native app: `app/` (xcodegen `project.yml`, one SwiftUI target for iPhone, iPad and Mac, bundle id `com.nulljosh.bible`). KJV is bundled as `app/Sources/Resources/kjv.json` (public domain text, cleaned from thiagobodruk/bible, MIT). KJV only. The NIV and its BibleGateway sheet were cut 2026-10-31 so nothing in the app is web (Joshua's call, after the 1.3.0 rejection). Build: `cd app && xcodegen generate && xcodebuild -scheme Bible -destination 'platform=macOS' test`. QA launch flag: `-showBooks YES` opens the book picker.
- The King James only (Joshua, 2026-10-31). Do not add versions without being asked.
- Design tokens: `brand/tokens.css`, the single source. `./deploy.sh` copies it, `icon.svg`, `mark.svg` and the favicons into `landing/`, then runs `wrangler deploy` to elah.jaybulb.com (bible.jaybulb.com still serves). A push deploys nothing.
- Icon: `Bible.icon` (Icon Composer), made by `make_brand.py` from the brand skill. Glyph is an open book with a ribbon, accent `#1745a8`. Rebuild through the `brand` skill, never hand-edit `icon-1024.png`.
- `docs/roadmap.md` holds the parity matrix and version plan. Versions follow honest semver: features are minors, fixes are patches, a major only on Joshua's call.
- Never add accounts, analytics or ads. Free or $1, nothing else.
- Around the fire (branch `stories`): Jesus telling the stories behind the verses he quotes, on Today and as a video. The script is `stories/around-the-fire.json`; `python3 stories/make.py` speaks it (ElevenLabs, cached in `stories/out/`, needs `ELEVENLABS_API_KEY`), writes the app's `around-the-fire.m4a` and `.json` (captions, scenes, mouth shapes), and renders `stories/out/around-the-fire.mp4`. The picture is our own drawing, `app/Sources/Fireside*.swift`: one view, played live in the app and compiled with `stories/render.swift` for the video. `stories/ambience.py` makes the sound under the voice from noise and sine waves, timed to the drawing. A new story needs a scene there and its sound here; a `"cuts"` entry in the JSON changes scene partway through a segment. `--sheet` makes stills only. `python3 stories/check.py` then proves every verse was actually spoken. Verses go in by reference, never typed; everything else is dramatized and labelled so. Give each chapter's first segment `"new": true` so an edit re-speaks only that chapter. The key is shared with Kernel's read-aloud: check the balance first. The idea being tested is every chapter told by its own character.

## The loop

A `/loop` builds the roadmap in `docs/roadmap.md` one version at a time. Its state, next steps and restart prompt are in [docs/LOOP-HANDOFF.md](docs/LOOP-HANDOFF.md). Read it before picking the next version or touching the store steps.
