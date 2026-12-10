# Lumus

Lumus is a macOS app for designing animated wallpapers. You pick colors, text and motion, watch a live preview, and apply the result to the desktop and the lock screen. The interface is in Brazilian Portuguese.

## Features

- A gallery of five starting styles: Slide, Pôr do sol, Menta, Lavanda and Noite.
- A full-screen editor with a floating panel:
  - Colors: 2 to 6 colors with the system color picker, plus ready-made palettes.
  - Motion: three styles (Líquido, Aurora, Malha), speed, intensity, glow and grain.
  - Text: content, typography (mixed, sans or serif), position, size and color. You can also edit the text directly on the preview.
- A live preview drawn by the same Metal renderer that exports the final video.
- Apply renders a seamless 30-second loop at 60 fps, at the native resolution of the main display, as HEVC Main 10 with temporal layers.
- The desktop animation runs in a background agent that starts at login.
- The lock screen plays the video as a custom macOS aerial. An optional target also selects it as the screen saver.
- A menu bar icon turns the desktop animation off and on. When it is off, the agent process ends and the desktop shows your regular macOS wallpaper.
- `lumusctl`, a command-line tool that applies, exports and inspects everything without the interface.

## Requirements

- macOS 26 or later on Apple silicon. Lumus was built and tested on macOS 27.2.1 with an M4.
- Xcode 27 with Swift 6.4.
- A Developer ID Application or Apple Development signing identity in your keychain, and network access during the build. `scripts/build-app.sh` signs every bundle with the Developer ID identity when there is one, with the hardened runtime and a secure timestamp from Apple.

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

To run the tests and the linter:

```bash
swift test
swiftlint lint --quiet Sources Tests
```

You can also open the package in Xcode with `xed .` to run the tests and to work on the editor.

## Usage

1. Install from the DMG. Drag Lumus to Applications and open it from there. If you open it straight from the image, Lumus asks you to move it to Applications and quits. If you built Lumus yourself, open `build/Lumus.app`.
2. Pick a style in the gallery and adjust colors, text and motion.
3. Close System Settings, then click "Aplicar". Lumus writes to the wallpaper catalog that System Settings also writes, so it refuses to install while System Settings is open.
4. Use the menu bar icon to turn the desktop animation off or on, or to open the editor.

## lumusctl

`lumusctl` lives inside the app bundle. After a DMG install it is at `/Applications/Lumus.app/Contents/MacOS/lumusctl`. In a local build it is at `build/Lumus.app/Contents/MacOS/lumusctl`.

| Command | What it does |
| --- | --- |
| `export [--preset NAME] [--text TEXT] [--size WxH] [--out DIR]` | Renders the video and a still image without installing them |
| `apply [--preset NAME] [--text TEXT] [--targets desktop,lockScreen,screenSaver]` | Renders and installs a wallpaper |
| `status` | Prints the applied wallpaper, the agents, the aerial selection and the catalog |
| `repair-agent` | Registers the background helpers again when they are stale |
| `animation` | Prints `on` or `off` |
| `stop` | Turns the desktop animation off |
| `start` | Turns the desktop animation on |

Preset names are `slide`, `sunset`, `mint`, `lavender` and `night`.

## How it works

| Part | Role |
| --- | --- |
| `LumusCore` | Domain types, Metal renderer, video exporter and installers |
| `Lumus` | The SwiftUI editor |
| `LumusAgent` | Plays the applied video behind the desktop icons, in a window at the desktop level of every display |
| `LumusMenu` | The menu bar icon, which keeps running while the desktop animation is off |
| `lumusctl` | The command-line tool |

`LumusAgent` and `LumusMenu` are nested app bundles in `Lumus.app/Contents/Library/LoginItems`, registered with `SMAppService`.

## Limitations

- The lock screen integration relies on the aerial catalog under `~/Library/Application Support/com.apple.wallpaper`. Apple does not document it, so a macOS update can change it. Applying again or running `lumusctl repair-agent` fixes the common cases.
- Lumus is distributed outside the Mac App Store and does not use the App Sandbox, because the sandbox does not allow writing to the system wallpaper catalog.

## License

Copyright (c) 2026 httpepo. All rights reserved. See [LICENSE](LICENSE).
