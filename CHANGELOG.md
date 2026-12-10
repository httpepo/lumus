# Changelog

All notable changes to Lumus are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and Lumus follows [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [1.2.0] - 2026-12-10

### Added

- Releases include `Lumus-<version>.dmg`, built by `scripts/build-dmg.sh`. You install it by dragging Lumus to Applications.
- Opened from a read-only location, such as the mounted disk image, Lumus asks you to move it to Applications and quits, instead of registering its helpers there.

### Changed

- Builds sign with a secure timestamp from Apple, so the signature stays valid after the certificate expires.
- Builds sign with the hardened runtime, and with a Developer ID when the keychain has one.

### Fixed

- The release DMG is signed with a Developer ID, notarized and stapled, so Gatekeeper opens Lumus on a Mac that downloaded it instead of saying Apple could not verify it.

## [1.1.0] - 2026-12-09

### Added

- App icon with the Lumus symbol in the light, dark, clear and tinted appearances.
- Lumus blue accent color for buttons, toggles and sliders, shown when the macOS accent color is set to Multicolor.

### Changed

- The menu bar icon shows the Lumus symbol.

## [1.0.0] - 2026-12-09

### Added

- Style gallery with five starting styles: Slide, Pôr do sol, Menta, Lavanda and Noite.
- Full-screen editor with a floating panel for colors (2 to 6), motion (Líquido, Aurora, Malha, speed, intensity, glow, grain) and text (content, typography, position, size, color).
- Text editing directly on the preview.
- Live preview drawn by the Metal renderer that also exports the video.
- Apply, which renders a seamless 30-second loop at 60 fps at the native resolution of the main display, as HEVC Main 10 with temporal layers.
- Animated desktop through the `LumusAgent` background helper, started at login.
- Lock screen video through a custom macOS aerial, with an optional screen saver target.
- Menu bar icon (`LumusMenu`) that turns the desktop animation off and on and opens the editor.
- `lumusctl` command-line tool with `export`, `apply`, `status`, `repair-agent`, `animation`, `stop` and `start`.
- Automatic repair of the background helpers' registration when the app opens.

[Unreleased]: https://github.com/httpepo/lumus/compare/v1.2.0...HEAD
[1.2.0]: https://github.com/httpepo/lumus/compare/v1.1.0...v1.2.0
[1.1.0]: https://github.com/httpepo/lumus/compare/v1.0.0...v1.1.0
[1.0.0]: https://github.com/httpepo/lumus/releases/tag/v1.0.0
