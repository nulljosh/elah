# Elah handoff (2026-12-30)

## Where things stand

- Live in the store: iOS 2.2.0 and Mac 1.3.0.
- 2.5.0 is on `main`: Around the fire, three tabs (Bible first since 2.6.0, then Today, Map), a new Today, a navy Map. On a small screen the translation is picked in the Reading sheet, because Search took its place on the toolbar.
- Build 202612300242 is uploaded for iPhone, iPad and Mac, and goes to the internal TestFlight group `testing`. The 2.5.0 drafts have their release notes. Nothing is submitted.
- The web app has the same features (no daily reminder) and the new landing page is live. `./deploy.sh` ships it; a push deploys nothing.
- ASC record 6829146794. App Privacy is Data Not Collected.

## Before submitting 2.5.0

1. Watch the Walk recording from GitHub (iPhone, iPad, Mac): `gh run download <id> -R nulljosh/elah`.
2. Retake the store pictures (Shots workflow). The ones on the listing still show the old tabs.
3. Attach the builds to both drafts.
4. Submit only on Joshua's yes, and only when `week_gate.py` (apple-release skill) allows it.

## Upload a build

Bump `CURRENT_PROJECT_VERSION` in `app/project.yml`, then:

```sh
asc workflow run upload-ios    # iPhone and iPad
cd app && asc xcode archive --project Bible.xcodeproj --scheme Bible --archive-path ../.asc/artifacts/ElahMac.xcarchive --overwrite \
  --xcodebuild-flag=-destination --xcodebuild-flag=generic/platform=macOS --xcodebuild-flag=-allowProvisioningUpdates
asc xcode export --archive-path ../.asc/artifacts/ElahMac.xcarchive --export-options MacExportOptions.plist \
  --xcodebuild-flag=-allowProvisioningUpdates --overwrite --pkg-path ../.asc/artifacts/Elah.pkg
asc builds upload --app 6829146794 --pkg ../.asc/artifacts/Elah.pkg --version 2.5.0 --build-number <the new number>
```

## Open

- The full hour of Around the fire, after the ElevenLabs credits reset on 2027-01-02. Kernel shares the key, so check the balance first.
- A character telling every chapter; John first (see the roadmap).
- A match-cut trailer for the landing page.
- Map zoom: from chapter arcs (`arcs.json`) down to verse arcs inside a range (`xrefs.json`), coloured by `arcReach`.
- Witnesses, one source per round, in `witnesses.json`: Mara bar Serapion, Lucian (Peregrinus 11 to 13), Sanhedrin 43a (disputed), 1 Clement, Ignatius, Polycarp, Justin Martyr, Thallus, Tel Dan, Erastus, Nazareth (disputed). Grade them honestly and check every verse against `kjv.json`.
- Font: Joshua wants one that looks like San Francisco with proportional spacing. Check the bundled Elah Sans against that before changing anything.
