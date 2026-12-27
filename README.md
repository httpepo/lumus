# Lumus

Lumus is a macOS app for designing animated wallpapers. You pick colors and motion, place texts, emojis and images, watch a live preview, and apply the result to the desktop and the lock screen. A wallpaper can follow the system appearance and switch between light and dark by itself. The interface is in English and Brazilian Portuguese.

## Features

- A home screen with the Lumus logo and name, large and centered, and one grid under them: the "New Wallpaper" card, then your wallpapers, then a card for each of the five starting styles (Sky, Sunset, Mint, Lavender and Night).
- Updates from the home screen. When a newer Lumus is out, a "New in Lumus" panel appears under the logo with an "Update" button:
  1. "Update" downloads `Lumus-<version>.dmg` from the GitHub release and shows the progress in a sheet.
  2. Lumus checks that the disk image is signed by the same Developer ID team as the running app. It does this before it mounts the image.
  3. Lumus copies the new app out of the image. It checks the copy against the designated requirement and the bundle identifier of the running app, and against the version of the release. Lumus checks the copy again right before it installs the new version.
  4. Lumus asks you to restart. "Restart Now" installs the new version, restarts the desktop animation and the menu bar icon if they run, and opens the new Lumus.
  5. "Later" keeps the checked copy ready until you quit Lumus. Until then, the panel shows a "Restart" button.

  If a step fails, the sheet says what went wrong and offers "Download from GitHub", which opens the release page.
- The library saves each wallpaper while you edit it. From the home screen you open, rename, duplicate or move a wallpaper to the Trash.
- The "+" in the toolbar (⌘N) and the "New Wallpaper" card at the start of the grid create a wallpaper in the Sky style and open it in the editor. A style card does the same in its own style.
- A full-screen editor with a floating panel:
  - Colors: 2 to 6 colors with the system color picker, preset palettes, and the switch that makes the wallpaper follow the system appearance.
  - Motion: three built-in styles (Liquid, Aurora, Mesh) or an animation of your own, plus speed, intensity, glow and grain.
  - Elements: texts in any font installed on the Mac, emojis and images, with a list of layers.
- Elements go anywhere on the preview. You drag them with a snap to the center lines, resize them from the corner handle and double-click a text to edit it.
- A shader editor for animations of your own, written in Metal. It shows errors as you type, has a reference and five examples, and imports `.metal` files.
- Light and dark versions of the same wallpaper. Lumus derives the dark palette, and the Light and Dark control in the editor lets you adjust each version.
- A live preview drawn by the same Metal renderer that exports the final video.
- Apply renders a seamless 30-second loop at 60 fps, at the native resolution of the main display, as HEVC Main 10 with temporal layers. Lumus keeps the video, so it renders a wallpaper again only when you change its design or the resolution of the main display.
- Every wallpaper that you applied to the lock screen stays in the **Lumus** category of System Settings > Wallpaper, under the name you gave it. Click one there to switch to it. The lock screen and the desktop animation both change, and Lumus renders nothing.
- The desktop animation runs in a background agent that starts at login. It crossfades to the wallpaper you pick, and between the light and dark videos when macOS switches appearance.
- The lock screen plays the video as a custom macOS aerial. An optional target also selects it as the screen saver.
- A menu bar icon turns the desktop animation off and on. When it is off, the agent process ends and the desktop shows your regular macOS wallpaper. Its Quit item ends the editor, the desktop agent and the menu bar icon itself. Lumus comes back at the next login or when you open it.
- English and Brazilian Portuguese. Lumus uses the language of macOS until you pick one in Settings (⌘, or the gear on the home screen) or in the Language menu of the menu bar icon. Lumus and the menu bar icon then reopen in that language. System Settings > General > Language & Region keeps the same choice for Lumus.
- `lumusctl`, a command-line tool that applies, exports and inspects everything without the interface.

## Requirements

- macOS 26 or later on Apple silicon. Lumus was built and tested on macOS 27.2.1 with an M4.
- Xcode 27 with Swift 6.4.
- Optionally, the Inter and Instrument Serif fonts. When they are installed, the interface and the mixed, sans and serif text styles use them. Otherwise Lumus uses the system fonts.
- A Developer ID Application or Apple Development signing identity in your keychain, and network access during the build. `scripts/build-app.sh` signs every bundle with the Developer ID identity when there is one, with the hardened runtime and a secure timestamp from Apple.

## Install

Install Lumus with Homebrew:

```bash
brew install --cask httpepo/tap/lumus
```

The cask installs `Lumus.app` in `/Applications` and links `lumusctl` into Homebrew's `bin`. Lumus updates itself, so the cask sets `auto_updates true`. Homebrew then upgrades Lumus only when the app in Applications is older than the cask, so `brew upgrade` leaves a Lumus that already updated itself alone.

Without Homebrew, download `Lumus-<version>.dmg` from [Releases](https://github.com/httpepo/lumus/releases), open it and drag Lumus to Applications. If you open Lumus straight from the disk image, it asks you to move it to Applications and quits.

The home screen tells you when a new version is out. Lumus makes two network requests. Each time it opens, it asks the GitHub API for the latest release. After you click "Update", it downloads `Lumus-<version>.dmg` from that release.

## Uninstall

Quit Lumus before you remove it. Otherwise the desktop animation and the menu bar icon keep running until you log out.

1. In the Lumus menu bar icon, choose "Quit".
2. Run `brew uninstall --cask lumus`. If you installed from the DMG, move Lumus from Applications to the Trash instead.

To also move your saved wallpapers and the Lumus preferences to the Trash, see [Remove your wallpapers and settings](https://github.com/httpepo/homebrew-tap#remove-your-wallpapers-and-settings) in the tap.

## Build

```bash
scripts/build-app.sh
```

The script builds the Swift package and writes the signed app to `build/Lumus.app`. To package a release, check out its tag and run the DMG script:

```bash
git checkout v<version>
scripts/build-dmg.sh
```

The script stops if the working tree has changes, if HEAD is not the tag `v<version>`, or if the three plists in `Bundle` disagree on the version. It builds the app again and writes `build/Lumus-<version>.dmg`, which holds the app and a shortcut to Applications. It signs the image with your Developer ID, sends it to Apple for notarization, staples the ticket and checks that Gatekeeper accepts the image and the app inside it. A release needs a Developer ID Application certificate and a notarytool profile, saved once:

```bash
xcrun notarytool store-credentials lumus-notary --apple-id <apple-id> --team-id <team-id>
```

```bash
LUMUS_NOTARY_PROFILE=lumus-notary scripts/build-dmg.sh
```

An app signed only for development is blocked by Gatekeeper on any Mac that downloads it, with the message "Apple could not verify Lumus.app", so the script refuses to package without a Developer ID.

The updater in Lumus downloads `releases/download/v<version>/Lumus-<version>.dmg` and installs it only when it is signed by the same Developer ID team as the running app, so keep that asset name and sign every release with the same team.

After you publish the release on GitHub, the workflow in [httpepo/homebrew-tap](https://github.com/httpepo/homebrew-tap) updates the Homebrew cask to the new version within six hours, or right away with this command:

```bash
gh workflow run update-casks.yml --repo httpepo/homebrew-tap
```

The workflow updates every cask in the tap to its latest release, not only Lumus.

To run the tests and the linter:

```bash
swift test
swiftlint lint --quiet Sources Tests
```

When you add or change a text in the interface, sync the string catalog:

```bash
scripts/sync-strings.sh
```

The script builds the app and the menu bar helper with the compiler's string extraction and updates `Bundle/Localizable.xcstrings`. Each key is the Brazilian Portuguese text in the code. Give each new entry an English value, and delete the entries that the script marks as stale. `swift test` fails while an entry has no English value or is stale, and `scripts/build-app.sh` stops when the catalog does not match the code.

You can also open the package in Xcode with `xed .` to run the tests and to work on the editor. Running the Lumus scheme there starts only the editor. The menu bar icon and the desktop animation are helper apps that exist only inside the bundle that `scripts/build-app.sh` assembles, so open `build/Lumus.app` to try them.

## Usage

1. Open Lumus from Applications after you [install](#install) it. If you built Lumus yourself, open `build/Lumus.app`.
2. Pick a style or click "+" on the home screen, or open one of your wallpapers, and adjust colors, motion and elements. Lumus saves as you go.
3. Close System Settings, then click "Apply". Lumus writes to the wallpaper catalog that System Settings also writes, so it refuses to install while System Settings is open.
4. To switch to a wallpaper that you already applied, open System Settings > Wallpaper and click it in the **Lumus** category. You can also apply it again in Lumus, which takes about three seconds.
5. Use the menu bar icon to turn the desktop animation off or on, to open the editor, to change the language, or to quit every part of Lumus.

## lumusctl

`lumusctl` lives inside the app bundle. A Homebrew install links it into Homebrew's `bin`, so `lumusctl` runs from any shell. After a DMG install it is at `/Applications/Lumus.app/Contents/MacOS/lumusctl`. In a local build it is at `build/Lumus.app/Contents/MacOS/lumusctl`.

| Command | What it does |
| --- | --- |
| `export [--preset NAME] [--text TEXT] [--design FILE] [--size WxH] [--out DIR] [--still-only]` | Renders the video and a still image without installing them |
| `apply [--preset NAME] [--text TEXT] [--design FILE] [--targets desktop,lockScreen,screenSaver]` | Installs a wallpaper, and renders it first if it has no video yet |
| `status` | Prints the applied wallpaper, the exported wallpapers, the agents, the aerial selection and the catalog |
| `repair-agent` | Registers the background helpers again when they are stale |
| `animation` | Prints `on` or `off` |
| `stop` | Turns the desktop animation off |
| `start` | Turns the desktop animation on |
| `quit` | Quits the editor and ends the desktop agent and the menu bar icon until the next login or until you open Lumus |
| `language system\|en\|pt-BR` | Saves the interface language, then reopens the editor and restarts the menu bar icon if they run |

Preset names are `sky`, `sunset`, `mint`, `lavender` and `night`. `--design` reads a saved wallpaper, such as `~/Library/Application Support/Lumus/Library/<id>/wallpaper.json`, or a design JSON, and replaces `--preset` and `--text`. `--still-only` writes the still and thumbnail PNGs and skips the video. A design that follows the system appearance also gets its `-dark` files. `apply` reuses a video only for a saved wallpaper. A preset or a design JSON is rendered each time, and the next `apply` replaces it.

## How it works

| Part | Role |
| --- | --- |
| `LumusCore` | Domain types, Metal renderer, video exporter, library and installers |
| `Lumus` | The SwiftUI app: home screen, library, editor and shader editor |
| `LumusAgent` | Plays the applied video behind the desktop icons, in a window at the desktop level of every display, and switches when you pick another Lumus wallpaper in System Settings |
| `LumusMenu` | The menu bar icon, which keeps running while the desktop animation is off |
| `lumusctl` | The command-line tool |

`LumusAgent` and `LumusMenu` are nested app bundles in `Lumus.app/Contents/Library/LoginItems`, registered with `SMAppService`.

Each exported wallpaper has a folder in `~/Library/Application Support/Lumus/Applied` with its videos, its thumbnails and `export.json`, which records the wallpaper and the size it was rendered from. Applying an edited wallpaper replaces its earlier export. After you move a wallpaper to the Trash in Lumus, the next apply to the lock screen removes its export and its item in System Settings.

## Limitations

- The lock screen integration relies on the aerial catalog under `~/Library/Application Support/com.apple.wallpaper`. Apple does not document it, so a macOS update can change it. Applying again or running `lumusctl repair-agent` fixes the common cases.
- A light and dark wallpaper is one item with a light and a dark video. System Settings shows it with the **Automatic**, **Light** and **Dark** choice, and macOS plays the video that matches. Apple does not document this either. It works on macOS 27.3. A macOS whose own catalog has no such items gets only the light video on the lock screen.
- Each exported wallpaper takes disk space, about 107 MB for each appearance at 3024 × 1964. The copy that macOS plays shares its blocks with the Lumus copy on APFS, so it adds nothing.
- macOS may delete the video of a wallpaper that is not in use when the disk runs low. The next apply to the lock screen puts it back.
- The desktop animation plays one wallpaper on every display and Space. It follows the wallpaper that you pick for all Spaces. If you turn off **Show on all Spaces** in System Settings, it stays on the wallpaper it was playing.
- A text keeps the PostScript name of its font. On a Mac without that font, the text renders in the system font.
- A Mac whose language list has neither English nor Portuguese shows Lumus in Brazilian Portuguese until you pick English in Settings.
- Lumus is distributed outside the Mac App Store and does not use the App Sandbox, because the sandbox does not allow writing to the system wallpaper catalog.

## License

Copyright (c) 2026 httpepo.

Lumus is free software: you can redistribute it and/or modify it under the terms of the GNU General Public License as published by the Free Software Foundation, version 3 or (at your option) any later version. It is distributed WITHOUT ANY WARRANTY. See [LICENSE](LICENSE) for the full text.
