# Building and contributing

This guide is for building Soundpad from source and working on its code. For what the app does and how to use it, see the [README](README.md).

## Requirements

- [Flutter](https://docs.flutter.dev/get-started/install) 3.50 or newer, stable channel (Dart 3.14).
- **Windows**: Visual Studio 2022 or newer with the **Desktop development with C++** workload.
- **Linux**: the usual Flutter desktop packages, e.g. on Debian / Ubuntu:

  ```bash
  sudo apt-get install clang cmake ninja-build pkg-config libgtk-3-dev libx11-dev libxi-dev libmpv-dev
  ```

  The X11 and XInput files are for the system-wide shortcuts ([nativeapi](https://pub.dev/packages/nativeapi)), whose native code is built with the app; libmpv plays the audio ([media_kit](https://pub.dev/packages/media_kit)) and has to be installed where the app runs (`libmpv2`).

- **macOS**: Xcode and CocoaPods.

`flutter doctor` tells you what is missing. On Windows and macOS the first build downloads an audio-only libmpv for [media_kit](https://pub.dev/packages/media_kit) and bundles it, so no audio library has to be installed there.

Optionally, install [Task](https://taskfile.dev/installation/) (`winget install Task.Task`, `brew install go-task`, or your distribution's package) for the shortcuts in `Taskfile.yml`:

| Command | What it does |
| --- | --- |
| `task` | Lists the tasks |
| `task dev` | Runs the app in debug mode with hot reload on this system (`task dev TARGET=linux` to pick one) |
| `task check` | Regenerates the translations, then formatting check, `flutter analyze` and `flutter test` |
| `task i18n` | Generates `lib/src/strings*.g.dart` from `locales/` with slang |
| `task release` | Optimized, obfuscated release build for this system (`task release TARGET=linux` to pick one). The debug symbols go to `build/symbols`, outside the bundle; keep them for each shipped version to decode crash stack traces with `flutter symbolize` |
| `task package` | Windows only: `task release`, then a setup installer and a portable zip in `build/dist` (`task package:installer` and `task package:zip` repack the last release). The installer needs [Inno Setup](https://jrsoftware.org/isinfo.php) 6.3 or newer, with `iscc` on the `PATH` (`winget install JRSoftware.InnoSetup`, then add its folder) |
| `task icons` | Renders `assets/icon/soundpad.svg` to the icon PNGs, then makes the Windows and macOS icons with [icons_launcher](https://pub.dev/packages/icons_launcher); needs [Inkscape](https://inkscape.org). To change only the PNGs, run `dart run icons_launcher:create` |
| `task clean` | `flutter clean`, then `flutter pub get` |

## Build and run

From the repository root:

```bash
flutter pub get
flutter run -d windows         # or -d linux, -d macos
flutter build windows          # release build
```

The release build goes to `build/windows/x64/runner/Release/` (`build/linux/x64/release/bundle/` on Linux, `build/macos/Build/Products/Release/` on macOS); ship the whole folder.

## Packaging for Windows

`task package` makes the two downloads of a Windows release in `build/dist`, named after the `version` in `pubspec.yaml`:

- `soundpad-<version>-windows-x64-setup.exe`: an installer made by Inno Setup from [`windows/installer/soundpad.iss`](windows/installer/soundpad.iss), in English or Portuguese. It installs for the current user without administrator rights (or for all users, if chosen), adds a Start menu entry and optionally a desktop one, and registers an uninstaller. Keep its `AppId`: upgrades and the uninstaller find the app by it.
- `soundpad-<version>-windows-x64-portable.zip`: a `Soundpad` folder to extract anywhere and run `soundpad.exe` from. Settings still go to the user profile (`%APPDATA%`), and the library to the Music folder, as with the installer. The app keeps its library in a `Soundpad` folder inside the XDG music directory on every system (`$XDG_MUSIC_DIR`, then `user-dirs.dirs`, then `~/Music`) and creates it if it is missing, wherever it is started from.

## Logs

Logs go through `package:logging` to `dart:developer`, so they show up in the `flutter run` console and in DevTools.

## Checks

These must pass, with **no** issues, before a change is committed (`task check` runs all three):

```bash
dart format --output=none --set-exit-if-changed .
flutter analyze
flutter test
```

UI changes should also be checked by running the app in both the light and dark themes.

## Translations

Interface text uses [slang](https://pub.dev/packages/slang). Each language is a JSON file in [`locales/`](locales), named with the language and country codes; [`en-US.i18n.json`](locales/en-US.i18n.json) is the base and the fallback. Texts are grouped by area (`topBar`, `sidebar`, `settings`, `playback`, `rename`, `shortcut`, `delete`, `cover`, `empty`, `errors`), and the base file describes each one in an `@` entry next to it. Parameters are written in braces, with a type when they are not text:

```json
"delete": {
  "body": "\"{fileName}\" will be permanently deleted from disk.",
  "@body": "Body of the delete confirmation dialog."
},
"cover": {
  "formatsHint": "PNG, JPEG or WebP image, up to {maxMb: int} MB."
}
```

```dart
context.t.delete.body(fileName: name)
```

[`slang.yaml`](slang.yaml) configures the generator. `task i18n` (`dart run slang`) turns the files into `lib/src/strings*.g.dart`, which are committed: run it after every change to `locales/` (`task check` runs it too). `flutter test` fails when a language misses a text or uses different parameters than `en-US.i18n.json`.

- **Add a text**: add it and its `@` entry to `en-US.i18n.json`, and the text to every other locale, then run `task i18n`.
- **Add a language**: copy `en-US.i18n.json` to `<language>-<COUNTRY>.i18n.json` (e.g. `es-ES.i18n.json`), set `languageName` (the language's own name, with the country, such as `Español (España)`), translate the texts (the `@` entries can go) and run `task i18n`. It shows up in the language menu and is picked automatically when the system uses that language.

Then run the app, pick the language in the settings page (the button at the bottom of the sidebar, or `Ctrl+,`) and check that the text fits.

### Translating with an LLM (optional)

[slang_mcp](https://pub.dev/packages/slang_mcp), slang's [MCP server](https://pub.dev/packages/slang#-mcp-server), lets an AI assistant fill in missing translations. It is already a dev dependency of this project: look up how to add an MCP server in your assistant and use `dart run slang_mcp` as its command. Review the translations before committing.

## Project layout

```text
assets/fonts/       # Inter font (SIL Open Font License 1.1)
assets/icon/        # App icon source (soundpad.svg) and the PNGs rendered from it
locales/            # Translations (slang), one file per language; slang.yaml configures the generator
lib/
├── main.dart       # Bootstrap: logging, audio output, preferences, sounds folder, shortcuts
└── src/
    ├── app.dart         # App root, main page, in-app shortcuts, pad menu and dialogs
    ├── audio.dart       # Playback, volume, mute, position, output device
    ├── covers.dart      # Setting a pad's image from a file or URL
    ├── folders.dart     # Default sounds folder, opening it in the file manager
    ├── hotkeys.dart     # System-wide shortcuts and shortcuts.yml
    ├── i18n.dart        # Available languages, their texts (context.t) and system language detection
    ├── model.dart       # SoundItem, CategoryTab
    ├── pad.dart         # Pad, marquee title, category row
    ├── panels.dart      # Sidebar, search, volume, bottom bars
    ├── preferences.dart # Saved language, theme and output device
    ├── rename.dart      # Renaming a sound and its covers
    ├── scanner.dart     # Disk scan and cover pairing
    ├── settings.dart    # Settings page and its controller
    ├── strings*.g.dart  # Translations generated by slang from locales/ (do not edit)
    ├── theme.dart       # Colors, corners, fonts
    └── ui.dart          # Grid layout, formatting, drawn icons
test/               # Unit and widget tests
windows/ linux/ macos/   # Platform runners (window title and size)
```

Architecture, verified API notes for Flutter 3.50 and the packages in use (media_kit, nativeapi and others), and code rules are in [AGENTS.md](AGENTS.md).

## Commits

Commits follow Conventional Commits with a leading [gitmoji](https://gitmoji.dev), e.g. `✨ feat(app): add global search`. Scopes, checks and examples are in [`.agents/skills/conventional-commits-emoji`](.agents/skills/conventional-commits-emoji/project.md).

Do not commit anything from `sounds/`: it holds local, third-party audio and is ignored by git.

## License

Soundpad is licensed under either of [MIT](LICENSE-MIT) or [Apache-2.0](LICENSE-APACHE), at your option.

Unless you explicitly state otherwise, any contribution intentionally submitted for inclusion in the work by you, as defined in the Apache-2.0 license, shall be dual licensed as above, without any additional terms or conditions.
