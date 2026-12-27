# Changelog

All notable changes to Lumus are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and Lumus follows [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [2.4.0] - 2026-12-26

### Added

- Several Lumus wallpapers in System Settings. Each wallpaper that you apply to the lock screen gets its own item in the Lumus category of System Settings > Wallpaper, with its name and thumbnail. A click there switches to it at once, because its video is already rendered. A light and dark wallpaper is one item with the Automatic, Light and Dark choice of macOS.
- The desktop animation follows the Lumus wallpaper that you pick in System Settings, with a crossfade. If you switch while the animation is off, it plays the new wallpaper when you turn it on. After you pick a wallpaper that is not from Lumus, the animation keeps playing until you turn it off, as before.
- `lumusctl status` lists the exported wallpapers.

### Changed

- "Apply" keeps the video of each wallpaper and renders it again only after you change the design or the resolution of the main display. Before, it rendered the video every time and deleted the previous one. The wallpaper that you applied with an earlier version is rendered once more the next time you apply it.
- Applying an edited wallpaper replaces its earlier item in System Settings. After you move a wallpaper to the Trash in Lumus, the next "Apply" to the lock screen removes its video and its item.
- The Lumus category comes before the aerial categories of macOS in System Settings, so you do not scroll past them.
- `lumusctl apply --design` with a saved wallpaper keeps the name and the identity of that wallpaper, so it reuses the video that the app rendered.
- The desktop crossfades to a wallpaper that you apply, instead of cutting to it.

### Fixed

- The lock screen of a light and dark wallpaper plays the dark video in dark mode. Before, Lumus selected only the light video, so macOS played it in both. System Settings now shows such a wallpaper as the current one, with the Automatic choice.
- When the lock screen step of "Apply" fails, for example because System Settings is open, the rendered video is kept and the next try does not render it again.
- "Apply" removes the files of a wallpaper only after macOS accepted the new one, and it leaves alone a wallpaper that the screen saver still plays.
- An "Apply" that fails because System Settings is open no longer changes the wallpaper that the desktop plays at the next login.

## [2.3.2] - 2026-12-18

### Fixed

- "Apply" puts the video on the lock screen when the macOS wallpaper store keeps one linked choice for the wallpaper and the screen saver. This happened on macOS 27.3 with the default wallpaper. Lumus now selects its video in that linked choice, so the screen saver plays the video too, as it does when you pick the video in System Settings. Before, Lumus never selected the video. "Apply" stopped with "macOS didn't keep the video on the lock screen", left the desktop animation off and removed the video that the lock screen showed before.

## [2.3.1] - 2026-12-13

### Fixed

- The menu bar icon moves to the copy of Lumus that you open, as the desktop animation already does. Before, an icon that still ran from another copy of the app, such as a copy in another folder, kept running from there until it stopped.

## [2.3.0] - 2026-12-13

### Added

- Updates inside Lumus. When a newer version is out, the "Atualizar" button in the "Novidades" panel downloads `Lumus-<version>.dmg` from the GitHub release and shows the progress in a sheet. Before it mounts the disk image, Lumus checks that the image is signed by the same Developer ID team as the running app. It then checks the app inside against the designated requirement and the bundle identifier of the running app, and against the version of the release. Lumus checks the copied app again right before it installs the new version. "Reiniciar agora" installs the new version, restarts the desktop animation and the menu bar icon if they run, and opens Lumus again. "Depois" keeps the checked copy until you quit Lumus. The download is the second network request that Lumus makes, after the check for a new release when it opens.

### Changed

- The home screen shows the Lumus logo and name large and centered, with the supporting line under them, instead of the "O que há de novo?" title.
- The five starting styles are now cards in the wallpaper grid, the same size as the other cards, with an "Estilo" caption. The grid starts with "Novo wallpaper", then your wallpapers, then the styles.
- The "Novidades" panel appears under the logo only when a newer Lumus is out, and it holds only that update.

### Removed

- The "O que há de novo?" title, the "Comece por um estilo" row, the "Meus wallpapers" heading and the "Nenhum wallpaper ainda" message of an empty library.
- The four fixed items of the "Novidades" panel: Elementos livres, Animações próprias, Claro e escuro and Biblioteca.
- The update notice of 2.2.0: the `brew upgrade --cask lumus` command with its "Copiar comando" button after a Homebrew install, and the "Baixar" button that opened the release page after any other install. Lumus no longer checks whether Homebrew installed it.

## [2.2.0] - 2026-12-13

### Added

- A Homebrew cask in [httpepo/homebrew-tap](https://github.com/httpepo/homebrew-tap). `brew install --cask httpepo/tap/lumus` installs Lumus in Applications and links `lumusctl` into Homebrew's `bin`, so `lumusctl` runs from any shell. The cask follows each GitHub release within six hours, and `brew upgrade --cask lumus` installs the new version.
- An update notice on the home screen. Each time Lumus opens, it asks the GitHub API for the latest release, and a newer version shows first in the "Novidades" panel. A Homebrew install gets `brew upgrade --cask lumus` and a "Copiar comando" button. Any other install gets a "Baixar" button that opens the release page on GitHub. This check is the only network request Lumus makes, and a failed check shows nothing.

## [2.1.0] - 2026-12-12

### Added

- A fifth shader example, Pontilhado (Dither in English): light from the top drawn with 4×4 ordered (Bayer) dithering in square pixels over the first palette color. A faint grid of dots at the bottom thickens into a checkered mesh toward the top, the dots brighten along the palette, and soft clouds drift over the loop.

## [2.0.0] - 2026-12-12

### Added

- A home screen with the Lumus logo and "What's new?". It shows the five starting styles, a "Novidades" panel and "Meus wallpapers", the library of the wallpapers you made.
- The library saves each wallpaper while you edit it, with a thumbnail, in `~/Library/Application Support/Lumus/Library`. From the home screen you open, rename, duplicate or move a wallpaper to the Trash. A thumbnail older than its wallpaper, as after quitting right after an edit, is drawn again when the home screen opens.
- Free elements on the wallpaper: texts in any font installed on the Mac, emojis and images, anywhere on the screen. On the preview you click to select, drag with a snap to the center lines, resize from the corner handle and double-click a text to edit it. Delete removes the selection and Esc clears it. The Elementos panel lists the layers and duplicates, reorders and removes them.
- Custom animations. You write a Metal function `float3 animation(LumusInput in)` in a shader editor that shows errors as you type and keeps the last version that compiled. It comes with a reference, four examples (Ondas, Plasma, Listras and Bolhas) and import of `.metal` files. Command-Return uses the animation, so Return always types a new line. Saved animations live in `~/Library/Application Support/Lumus/Animations`.
- Light and dark wallpapers. The "Muda com o tema do sistema" switch creates a dark version with a derived palette and light text, and the Claro/Escuro control in the editor edits each one. Apply renders one video per appearance, and the desktop crossfades when macOS switches between light and dark.
- The lock screen aerial of a light and dark wallpaper carries a light and a dark variant.
- `lumusctl export` and `apply` take `--design FILE`, a saved wallpaper or a design JSON. `export --still-only` writes the still and thumbnail PNGs and skips the video. A design that follows the system appearance also gets its `-dark` files.
- A Quit item (⌘Q) at the bottom of the menu bar menu, and `lumusctl quit`. They quit the editor after it saves the wallpaper being edited and end the desktop agent and the menu bar icon. Lumus comes back at the next login or when you open it.
- A "+" in the home screen toolbar (⌘N) and a "Novo wallpaper" card at the start of "Meus wallpapers". Both create a wallpaper in the Sky style and open it in the editor, and the card also shows when the library is empty.
- The interface in English and Brazilian Portuguese, in the app and in the menu bar icon. Lumus uses the language of macOS until you pick one in the new Settings window (⌘, or the gear on the home screen) or in the Language menu of the menu bar icon, and both then reopen in that language. System Settings > General > Language & Region keeps the same choice. A Mac whose language list has neither English nor Portuguese shows Brazilian Portuguese until you pick English.
- `lumusctl language system|en|pt-BR`, which saves the interface language, then reopens the editor and restarts the menu bar icon if they run.
- `scripts/sync-strings.sh`, which updates `Bundle/Localizable.xcstrings`, the catalog of interface text, from the code. `scripts/build-app.sh` stops when the catalog does not match the code, and `swift test` fails while an entry has no English value.

### Changed

- Lumus is now open source under the GNU General Public License v3.0 or later, replacing the proprietary "All rights reserved" license.
- The app follows the Lumus design system from "Jobs of the future": its colors, gradients, capsule buttons and glass panels in light and dark, and the Inter and Instrument Serif typefaces when they are installed.
- The mixed, sans and serif text styles render with Inter SemiBold and Instrument Serif Italic when those fonts are installed, and with the system fonts otherwise.
- The home screen replaces the style gallery. In the editor, "Início" replaces "Novo wallpaper" and sits next to a field that renames the wallpaper.
- The Texto tab is now Elementos, and a wallpaper holds any number of texts instead of a single headline.
- Lumus opens a single window, and closing it quits the app after saving the wallpaper being edited. The desktop animation keeps playing.
- `lumusctl status` lists the dark video next to the light one.
- In Brazilian Portuguese, the home screen title reads "O que há de novo?" and the Quit item of the menu bar icon reads "Encerrar".
- The names that Lumus gives to new wallpapers, copies, texts and animations follow the interface language. Names you already saved do not change.
- The Slide style is now Céu in Brazilian Portuguese and Sky in English, and `lumusctl` takes `--preset sky` instead of `--preset slide`.

### Fixed

- The Lumus logo on the home screen was empty when Lumus ran from Xcode or `swift run`, because it read a `Symbol.svg` that only `scripts/build-app.sh` copied into the bundle. The logo and the menu bar icon now draw the symbol from the code.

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

[Unreleased]: https://github.com/httpepo/lumus/compare/v2.4.0...HEAD
[2.4.0]: https://github.com/httpepo/lumus/compare/v2.3.2...v2.4.0
[2.3.2]: https://github.com/httpepo/lumus/compare/v2.3.1...v2.3.2
[2.3.1]: https://github.com/httpepo/lumus/compare/v2.3.0...v2.3.1
[2.3.0]: https://github.com/httpepo/lumus/compare/v2.2.0...v2.3.0
[2.2.0]: https://github.com/httpepo/lumus/compare/v2.1.0...v2.2.0
[2.1.0]: https://github.com/httpepo/lumus/compare/v2.0.0...v2.1.0
[2.0.0]: https://github.com/httpepo/lumus/compare/v1.2.0...v2.0.0
[1.2.0]: https://github.com/httpepo/lumus/compare/v1.1.0...v1.2.0
[1.1.0]: https://github.com/httpepo/lumus/compare/v1.0.0...v1.1.0
[1.0.0]: https://github.com/httpepo/lumus/releases/tag/v1.0.0
