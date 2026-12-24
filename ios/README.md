# Three Fires Left for iPhone and iPad

A small native app that shows the game in a full-screen web view, like `android/` does. It needs iOS 16.4 or newer. The game files are inside the app, and it works offline.

No Mac is needed. GitHub builds and tests it on its own Macs, free of charge because this repository is public (`.github/workflows/ios.yml`). Every push that touches `ios/` does that with the newest published version of the game.

| File | What it does |
| --- | --- |
| `App/GameController.swift` | The web view, vibration, and what the page finds before it starts (`window.HTH_APP`) |
| `App/GameFiles.swift` | Hands the page its files from inside the app, under `fires://game/`. Never change that address: progress is stored under it |
| `App/Ads.swift` | The ads |
| `App/SaveCopy.swift` | A second copy of the progress, put back if iOS clears the web view's storage |
| `App/Probe.swift` | For the automatic test, only in test builds |
| `tools/game.mjs` | Puts the published game, checked against its signature, or the source folder into `game/` |
| `test/` | Plays the game on simulated devices, takes pictures and checks that progress survives |

## What differs from Android

- **Updates come only through the App Store.** Apple's rule 2.5.2 forbids an app to download code that changes it, so there is no updater here. Each game version needs a new build and a review by Apple.
- **Child-safe ads.** `App/Ads.swift` shows Google's ads marked for children, rated for all ages, to every player (Jao's choice: a normal App Store listing, not the Kids category). It shows Google's test ads until `AD_APP`, `AD_UNIT_REWARDED` and `AD_UNIT_BETWEEN` in the project's build settings hold our own numbers. Never send a version with test ads to App Store review; TestFlight is fine. `tools/game.mjs` hides all ads if the game's `js/ads.js` doesn't know the provider `app`.
- The app's ID is `com.ottermeow.threefiresleft`. It can be changed until the first upload.
- `window.hthPause()`, if the game has it, is called when a call or Control Centre comes up.

## Sending a version to TestFlight and the App Store

Needs a paid Apple Developer account, an app record in App Store Connect, and four secrets in this repository (Settings, Secrets and variables, Actions): `APPLE_KEY` (the text of an App Store Connect API key file, role Admin), `APPLE_KEY_ID`, `APPLE_ISSUER_ID`, `APPLE_TEAM_ID`. Then run the workflow by hand with "Send it to TestFlight". The button only appears once the workflow is on the default branch. This last step has not been tried yet, because it needs the account.
