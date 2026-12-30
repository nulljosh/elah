# Elah loop handoff (2026-12-30, early morning)

## What the loop is

Build `docs/roadmap.md` one version at a time. It reached 3.0.0 and is stopped.

## Where things stand

- Live in the store: iOS 2.2.0 and Mac 1.3.0.
- 3.0.0 (build 202612300323) went to App Review on 2026-12-30 on Joshua's yes: iPhone with both Elah Pro plans, then Mac. GitHub release v3.0.0 is out and the web is deployed. See CLAUDE.md for what Pro locks.
- Builds also reach the internal TestFlight group `testing`. TestFlight is Apple's sandbox, so it shows the free app and buying costs nothing.
- The web stays free: it has no accounts to sell to. `./deploy.sh` ships it; a push deploys nothing.
- ASC record 6829146794. App Privacy is Data Not Collected.

## Next, in order

1. Watch the review. A likely rejection is 3.1.2 (a subscription on features that never change): chapter videos added over time would answer it.
2. Try a purchase in TestFlight. Check the plans screen names the 3-day trial (it did not yet on the Mac on submission day).
3. Retake the store pictures (Shots workflow). The ones on the listing are from 2.2.0.
4. Watch the Walk recording from GitHub: `gh run download <id> -R nulljosh/elah`. The UI tests have not run on an iPhone yet.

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
/loop Elah: check the 3.0.0 review, then work through docs/LOOP-HANDOFF.md and docs/roadmap.md one version at a time. Submit nothing without a yes.
```
