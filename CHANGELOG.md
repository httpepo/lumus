# Changelog

All notable changes to Lumus are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and Lumus follows [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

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

[1.0.0]: https://github.com/httpepo/lumus/releases/tag/v1.0.0
