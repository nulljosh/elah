# Elah loop handoff (2026-12-30, night)

## What the loop is

Build `docs/roadmap.md` one version at a time. 3.0.0 is with App Review. The current work is the 3.1.0 store refresh, which lives on PR 47 (branch `elah-store-kit`) and is not merged.

## Where things stand

- Live in the store: iOS 2.2.0 and Mac 1.3.0.
- 3.0.0 (build 202612300323, Elah Pro with two subscriptions and a 3-day trial) is waiting for App Review on iPhone and Mac. Nothing is approved yet. The GitHub release v3.0.0 is out and the web is deployed.
- PR 47 (`elah-store-kit`) is open, not merged. Branch `elah-store-kit-next` has been pushed onto it (screenshot caption tool, Product Hunt lead image, Watch picture job). It holds the purchase test (a Buy scheme, so it runs on CI only), a fix so the Mac tests stop crashing on GitHub's Intel Macs (no graphics chip), the App Store banner script (`scripts/header.swift`), the 3.1.0 store text and a new Product Hunt kit. The store name in the draft is "Elah: Illustrated Bible Map"; Joshua can veto it.
- The purchase test passed (run 52753040123, job `buy`): buy unlocks Pro, a restart keeps it, and expiry locks it.
- The banner is uploaded to the App Store asset library, but Apple will not place it while 3.0.0 is waiting for review.
- 3.1.0 build 202612300555 (iPhone, iPad and the Watch app) is on TestFlight and processed VALID. It is also saved at `.asc/artifacts/Elah-3.1.0.ipa`. The Mac 3.1.0 build is not made.
- New Tests and Shots runs (52756556264, 52756556321) are pending. No new store screenshots yet.
- The Apple sandbox test account does not exist. Apple's server returned error 500 three times when creating it.
- The web stays free and reading never asks for an account. Optional sign-in with Apple or email (PR 54, merged and deployed) syncs highlights, bookmarks, notes and the plan through the shared items table. No real Apple login has been completed yet. Apple's window says Kernel because the shared Services ID belongs to that app; Elah gets its own after 3.0.0 clears review.
- Google sign-in is built and tested in draft PR 55 (branch `google-sign-in`), not merged or deployed. It needs `https://elah.jaybulb.com` added as a JavaScript origin on the existing web client in Google Cloud project `jaybulb-signin`. The epiphany project was checked and rejected: its consent screen is unpublished, and publishing it would show a personal email as the support contact.
- Live QA of web sign-in with a real email account: 9 of 9 checks pass on elah.jaybulb.com (sign-in, wrong password, highlight, bookmark, note and reading plan syncing between a phone-size and a desktop browser, reload, removals, sign-out, no page errors). The offline end-to-end test on main passes 18 of 18. No real Apple login yet.
- Elah Pro is App Store only. People whose first copy is older than 2.7.0 keep Pro.
- `./deploy.sh` ships the web; a push deploys nothing.
- ASC record 6829146794. App Privacy is Data Not Collected.

## Next, in order

1. Google sign-in: once the origin is added to the jaybulb-signin web client, merge PR 55 and deploy the web, on Joshua's yes.
2. Read the Tests and Shots runs (52756556264, 52756556321). Download the Shots pictures, run `swift scripts/store_shots.swift <raw> screenshots`, and look at every one.
3. Make the Mac 3.1.0 build (see Upload a build).
4. When 3.0.0 is approved: make 3.1.0, add the text, the shots and the banner. Then Product Hunt. Do not launch on Product Hunt before 3.0.0 is live.
5. Watch the 3.0.0 review. A likely rejection is 3.1.2 (a subscription on features that never change): chapter videos added over time would answer it.
6. Check the plans screen names the 3-day trial in TestFlight.
7. Watch the Walk recording from GitHub: `gh run download <id> -R nulljosh/elah`. The UI tests have not run on an iPhone yet.

## Submitting with a subscription

`asc review submit` sends the version alone and leaves the plans out. For a first subscription make one submission (`asc review submissions-create`), add the version, the subscription group version and each subscription version (`asc review items add`), then `asc review submissions-submit`. Submit only on Joshua's yes.

## Upload a build

Bump `CURRENT_PROJECT_VERSION` in `app/project.yml`, then:

```sh
asc workflow run upload-ios    # iPhone and iPad
cd app && asc xcode archive --project Bible.xcodeproj --scheme Bible --archive-path ../.asc/artifacts/ElahMac.xcarchive --overwrite \
  --xcodebuild-flag=-destination --xcodebuild-flag=generic/platform=macOS --xcodebuild-flag=-allowProvisioningUpdates
asc xcode export --archive-path ../.asc/artifacts/ElahMac.xcarchive --export-options MacExportOptions.plist \
  --xcodebuild-flag=-allowProvisioningUpdates --overwrite --pkg-path ../.asc/artifacts/Elah.pkg
asc builds upload --app 6829146794 --pkg ../.asc/artifacts/Elah.pkg --version <the version> --build-number <the new number>
```

## Open

- The full hour of Around the fire, after the ElevenLabs credits reset on 2027-01-02. Kernel shares the key, so check the balance first.
- A character telling every chapter; John first (see the roadmap).
- A match-cut trailer for the landing page.
- Map zoom: from chapter arcs (`arcs.json`) down to verse arcs inside a range (`xrefs.json`), coloured by `arcReach`.
- Witnesses, one source per round, in `witnesses.json`: Mara bar Serapion, Lucian (Peregrinus 11 to 13), Sanhedrin 43a (disputed), 1 Clement, Ignatius, Polycarp, Justin Martyr, Thallus, Tel Dan, Erastus, Nazareth (disputed). Grade them honestly and check every verse against `kjv.json`.
- Font: Joshua wants one that looks like San Francisco with proportional spacing. Check the bundled Elah Sans against that before changing anything.

## Restart prompt

```
/loop Elah: read PR 47's purchase test (run 52753040123), then work through docs/LOOP-HANDOFF.md and docs/roadmap.md. 3.0.0 is with App Review; do not resubmit it. Submit nothing without a yes.
```
