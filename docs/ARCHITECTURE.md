# Architecture

Elah is a Bible reader for iPhone, iPad, Mac and the web, with a map that draws cross references as arcs between chapters. The app is one SwiftUI target (still named `Bible` in the project). The web reader is plain HTML and JavaScript with no build step. All text is bundled, in nine public domain translations.

## How it runs

- iPhone, iPad, Mac: everything is inside the app and works offline. Search, highlights, bookmarks, notes, reading plans, a verse of the day with an optional notification, and read aloud with the system voice.
- Web: `landing/read.html` loads each translation as a JSON file when asked and renders the passage in the browser.

## Files

| File | What it does |
|---|---|
| `app/Sources/BibleApp.swift` | App entry, tabs, reader and book picker |
| `app/Sources/Bible.swift` | Translations, verse lookup, references, cross references and outside sources |
| `app/Sources/ArcMap.swift` | The cross reference map |
| `app/Sources/Marks.swift` | Highlights, bookmarks, notes and the verse menu |
| `app/Sources/SearchView.swift`, `SavedView.swift`, `TodayView.swift` | Search, saved verses, and the Today tab |
| `app/Sources/Plans.swift` | Reading plans |
| `app/Sources/Plates.swift` | The Gustave Doré engravings set at their verses |
| `app/Sources/ReadingSettings.swift`, `LinkColours.swift`, `Theme.swift` | Type, colours and design values |
| `app/Sources/Speaker.swift`, `VerseImage.swift` | Read aloud and shareable verse cards |
| `app/Sources/Resources/` | Translations, cross references and engraving data as JSON |
| `app/project.yml` | XcodeGen project |
| `app/Tests/BibleTests.swift` | Tests |
| `landing/` | Website and web reader |
| `scripts/gen_xrefs.py`, `gen_plates.py` | Build the cross reference and engraving files from their sources |
| `deploy.sh`, `wrangler.toml` | Copy shared files into the site and publish it |

## Where data lives

The text, the cross references (from OpenBible.info) and the engravings (from Wikimedia Commons) ship with the app. Highlights, bookmarks, notes and settings are kept on the device. The app has no account and no sync. The web reader keeps the same things in the browser, and in the shared `items` table of jaybulb-api for someone who signs in (`landing/account.js`).

## Build and test

Run `xcodegen generate` in `app/`, then build the `Bible` scheme. `test.yml` builds the Mac app and runs the tests on each change to `app/`. `shots.yml` takes store screenshots on Mac, iPhone and iPad and runs the tests on an iPhone.

## Deploy

`./deploy.sh` copies the brand files, translations and engravings into `landing/`, then deploys that folder as static assets to elah.jaybulb.com. A push does not deploy. Store releases are scripted in `.asc/workflow.json`.
