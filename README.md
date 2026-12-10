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
- An Apple Development signing identity in your keychain. `scripts/build-app.sh` signs every bundle with it.

## Build

```bash
scripts/build-app.sh
```

The script builds the Swift package and writes the signed app to `build/Lumus.app`. To package the app for a release:

```bash
scripts/build-dmg.sh
```

The script builds the app again and writes `build/Lumus-<version>.dmg`, which holds the app and a shortcut to Applications. The app is signed for development and is not notarized, so on a Mac that downloaded the DMG, Gatekeeper blocks the first launch until you allow it in System Settings > Privacy & Security.

To run the tests and the linter:

```bash
swift test
swiftlint lint --quiet Sources Tests
```

You can also open the package in Xcode with `xed .` to run the tests and to work on the editor.

## Usage

1. Open `build/Lumus.app`.
2. Pick a style in the gallery and adjust colors, text and motion.
3. Close System Settings, then click "Aplicar". Lumus writes to the wallpaper catalog that System Settings also writes, so it refuses to install while System Settings is open.
4. Use the menu bar icon to turn the desktop animation off or on, or to open the editor.

## lumusctl

`lumusctl` lives inside the app bundle at `build/Lumus.app/Contents/MacOS/lumusctl`.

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
