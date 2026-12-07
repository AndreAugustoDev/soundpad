# AGENTS.md — Development & Architecture Guidelines

This document establishes architectural standards, development rules, and operational constraints for AI agents and human developers contributing to **Soundpad**, a desktop soundboard written in Flutter.

---

## 1. Project Overview

- Every subfolder of the sounds library becomes a **category** in the left sidebar; every supported audio file inside it becomes a **square pad**. Audio files placed directly in the library form the **root category** (`CategoryTab.isRoot`, name `rootCategoryName`, shown as **General** / `sidebarRootCategory`), listed first and only when it has sounds; when it is the only category, the sidebar leaves out the category list. The library's own `covers/` holds the root sounds' covers and is never a category.
- An image in the category's `covers/` folder sharing the audio file's stem (case-insensitive) becomes the pad cover, e.g. `memes/SOUND.mp3` + `memes/covers/sound.png`. Users add covers by hand or from a pad's context menu: **Set image…** opens one dialog whose field takes a pasted URL or file path, with a folder button that fills it through the file picker.
- Supported audio: `mp3`, `wav`, `ogg`, `flac`. Supported covers: `png`, `jpg`, `jpeg`, `webp`.
- Sounds can have **system-wide keyboard shortcuts**, set from a pad's context menu (**Set shortcut…**, a dialog that records the keys) and saved in `shortcuts.yml` at the library root, root sounds at the top level (`bell.mp3: Ctrl+Alt+0`, library path `bell.mp3`), then one block per category: `memes:` then `  airhorn.mp3: Ctrl+Alt+1`. The file can be edited by hand and is reread on every sync. Pressing a shortcut in any app plays its sound, or stops it if it is playing.
- The library is re-synchronized with disk every 500 ms, so files added, renamed or deleted externally show up without a restart.
- The library is a `Soundpad` folder inside the **XDG music directory, on every system** (`folders.defaultSoundsDir`): `$XDG_MUSIC_DIR`, else the `XDG_MUSIC_DIR` entry of `$XDG_CONFIG_HOME/user-dirs.dirs` (default `~/.config`), else `Music` in the home folder (`$HOME`, or `%USERPROFILE%` on Windows). It is resolved once at startup and created if missing. The settings page shows it, opens it in the file manager and switches it to another folder (**Change folder…**, saved in the preferences; **Use the default folder** goes back), asking first, when the current library has anything in it, whether its contents move along (`relocate`).
- Targets: Windows, Linux and macOS desktop. There is no web or mobile target (the app needs `dart:io`).

---

## 2. Toolchain & Dependencies

- **Flutter 3.50 stable / Dart 3.14**. Material lives in the separate **`material_ui`** package: import `package:material_ui/material_ui.dart`, never the deprecated `package:flutter/material.dart`. `material_ui` re-exports `widgets.dart` but not all of `foundation.dart`: import `package:flutter/foundation.dart` for `ValueListenable`, `defaultTargetPlatform` and friends.
- **Always check `pubspec.yaml` / `pubspec.lock` first** and use the modern, non-deprecated API of the exact resolved version. Never rely on legacy conventions or training-data memory. When unsure, read the package source in the pub cache (`flutter pub cache` dir, `hosted/pub.dev/<package>-<version>`) or its page on pub.dev for that version.

| Package              | Version | Role                                                    |
| -------------------- | ------- | ------------------------------------------------------- |
| `material_ui`        | 1.12    | Material widgets, themes and `GlobalMaterialLocalizations` |
| `media_kit`          | 1.2     | Audio playback through libmpv (FFmpeg decoders: MP3, WAV, OGG, FLAC and more), one `Player` per output device |
| `media_kit_libs_audio` | 1.0   | The audio-only libmpv: bundled on Windows (`libmpv-2.dll`) and macOS; on Linux it links the system's `libmpv` |
| `shared_preferences` | 2.5     | Saved language and theme                                 |
| `file_selector`      | 1.1     | System file picker for cover images (`openFile` with an `XTypeGroup` of extensions) |
| `nativeapi`          | 0.6     | System-wide shortcuts (`ShortcutManager`, Electron-style accelerators such as `Ctrl+Alt+K`), on Windows, macOS and Linux; its native code is built by `cnativeapi`'s build hook |
| `country_flags`      | 4.1     | Country flags of the language picker (`CountryFlag.fromCountryCode`, SVGs drawn by `jovial_svg`, no emoji) |
| `google_fonts`       | 9.0     | Loads Inter from the bundled `fonts/` files (`GoogleFontsLite`), with fetching from the network off |
| `yaml`               | 3.1     | Reading `shortcuts.yml` (`loadYaml`); the file is written by hand-built text |
| `slang`              | 4.19    | Type-safe translations generated from `locales/*.i18n.json` (`slang.yaml`, `task i18n`) |
| `intl`               | 0.20    | Plurals and formatting for the generated translations  |
| `logging`            | 1.3     | Structured logging                                      |
| `path`               | 1.9     | Path manipulation                                       |
| `slang_mcp`          | 0.2 (dev) | Optional MCP server so an LLM can translate `locales/` (`dart run slang_mcp`) |
| `flutter_lints`      | 6.0 (dev) | Lint set, extended in `analysis_options.yaml`         |
| `icons_launcher`     | 3.1 (dev) | Makes the Windows and macOS app icons (`task icons`), configured in `pubspec.yaml` |

### Version-specific API notes (already verified — follow them)

- **Flutter 3.50 / material_ui 1.12**
  - Localizations: `MaterialApp` takes `GlobalMaterialLocalizations.delegates` from `material_ui` and `supportedLocales` from `i18n`. Do not add `flutter_localizations` (nor `slang_flutter`, which pulls it in) as a dependency.
  - Theme extensions: app colors are a `ThemeExtension<Palette>` registered in `ThemeData.extensions`.
  - Colors: `Color.withValues(alpha: ..)` (not the deprecated `withOpacity`). Build hashed colors with `HSVColor`, which works on sRGB components.
- **media_kit 1.2**
  - `MediaKit.ensureInitialized()` loads libmpv and throws when it is missing (always under `flutter test`): `AudioEngine.start()` calls it and falls back to `AudioEngine.disabled()` instead of crashing. Each `Player` is its own mpv instance; the app makes two, the output and the monitor.
  - Every `Player` call is serialized by a lock, so a `stop()` issued after an `open()` always wins. `open(Media(path))` plays a local path as is (no `file:` URI needed); `stop()` empties the player and closes the file.
  - Tuning goes through `(player.platform as NativePlayer).setProperty(name, value)` with mpv option names: `vid=no`, `cache=no`, `cache-on-disk=no`, `audio-client-name=Soundpad` (the name in the system's volume mixer). `audio-buffer` does not change the start delay on WASAPI, so it is left at mpv's default.
  - `setVolume` takes a **percentage** (0–100). `state.position` / `state.duration` give the position (`Duration.zero` while unknown). `stream.completed` emits `true` at the end of the file. `stream.error` carries any mpv error line, including recoverable ones (a damaged frame from `ad`, or `lavf`'s "Failed to create file cache", logged for files that then play): `MpvPlayer.failures` reads `stream.log` instead and keeps errors from `cplayer` (unknown format), `file` and `stream` (cannot open), which are the ones that mean nothing will play (`fatalLogPrefixes`).
  - Output devices: `state.audioDevices` / `stream.audioDevices` (`AudioDevice(name, description)`, filled asynchronously just after the player starts), `setAudioDevice(..)`, `AudioDevice.auto()` for the system default. `name` is the driver and id (`wasapi/{..}`), `description` the system's name for it: devices are shown, saved and matched **by description**. mpv lists a device once per driver it knows (on Linux PipeWire, PulseAudio, ALSA...), so `AudioEngine` keeps the driver it lists first.
  - From a click to the first decoded audio takes about 60–140 ms on Windows; the device's own buffer comes on top.
- **nativeapi 0.6**
  - Import it with a prefix (`import 'package:nativeapi/nativeapi.dart' as native;`): it exports a `Shortcut` class of its own. Use `ShortcutManager.instance`.
  - Register with `requestRegistration(ShortcutOptions(accelerator: .., scope: ShortcutScope.global, ..), registrationKey)`, never with a `callback`: the native callback can run on another thread. The id it returns is `0` when refused at once. Windows, macOS and X11 decide synchronously (`getWithId(id)` holds the shortcut, or `isRegistrationPending(id)` is false when refused); the Wayland portal answers later with a `ShortcutRegisteredEvent` or `ShortcutRegistrationFailedEvent`. Presses arrive as `ShortcutActivatedEvent`, all events through `addListener` on this isolate (only with the app's message loop: `flutter test` gets none). `SystemHotkeys` keys its registrations `soundpad:<library path>` and `unregisterAll` releases only those (the native manager outlives a hot restart, so `SystemHotkeys.start()` clears leftovers in `loadDependencies`).
  - Key names are the accelerator grammar's: `isValidAccelerator` decides which exist (`A`, `1`, `F1`–`F24`, `Num0`–`Num9`, `NumAdd`, `Space`, `Up`, `PageUp`, `=`, ...), so `isKeyName` asks it and `keyNameOf` only turns Flutter's `keyLabel` into that grammar (`Arrow Up` → `Up`, `Numpad 5` → `Num5`). Never list keys by hand. The grammar accepts media keys, but Windows and Linux cannot register them.
  - Windows and X11 report key-down only. Native Wayland goes through the GlobalShortcuts portal. Linux builds need `libx11-dev libxi-dev` (pkg-config `x11` and `xi`). Calls go through FFI, which also works under `flutter test`.
- **google_fonts 9.0**
  - Import `package:google_fonts/google_fonts_lite.dart` and use `GoogleFontsLite.getFont(name, ..)` / `getTextTheme(name, theme)`: the full library generates a method per font. It is built on `material_ui`.
  - Each weight becomes a family of its own (`Inter_regular`, `Inter_600`, `familyOf(weight)`), with the plain name as fallback. A style must take the family of its weight: changing only `fontWeight` on an `Inter_regular` style makes the engine simulate the weight.
  - Files are found in the asset manifest by name, `<Family>-<Weight>.ttf` (`Inter-SemiBold.ttf`), declared under `assets:`, not `fonts:`. With `config.allowRuntimeFetching = false` a weight without a file throws instead of being downloaded.
  - Fonts load asynchronously through `FontLoader`: `loadFonts()` requests the shipped weights and awaits `pendingFonts()` before `runApp`, and `test/flutter_test_config.dart` does the same before every test (a font that finishes loading during a widget test schedules a frame after it ends). That file initializes the test binding for the asset bundle, then removes its `HttpOverrides` (which answer every request with 400) for the tests that start a local server.
- **shared_preferences 2.5**: use `SharedPreferencesWithCache.create(cacheOptions: SharedPreferencesWithCacheOptions(allowList: {..}))`, not the legacy `SharedPreferences.getInstance()`.
- **App icon**: `assets/icon/soundpad.svg` is the source. `task icons` renders it to `assets/icon/soundpad.png` and `soundpad_macos.png` (Apple's grid: the shape fills 824 of 1024 pixels), then `icons_launcher` makes `windows/runner/resources/app_icon.ico` and the macOS `AppIcon.appiconset` from them. Linux has no generated icon: `linux/CMakeLists.txt` installs `soundpad.png` in the bundle's `data/` and `my_application.cc` sets it as the window icon (`icons_launcher`'s Linux target is for Snap, which is not used). Never edit the generated files by hand.
- **macOS sandbox**: both `.entitlements` files grant `assets.music.read-write` (the default library lives in `~/Music`), `files.user-selected.read-write` (the cover picker, and a library folder chosen in the settings, written to while moving) and `network.client` (cover downloads). The sandbox only keeps a picked folder open for the session: without a security-scoped bookmark, a library outside `~/Music` cannot be read after a restart. A new kind of access needs its entitlement in both.
- **Window**: title, initial size (960×640) and minimum size (600×400) are set in the platform runners (`windows/runner/main.cpp` + `WM_GETMINMAXINFO` in `win32_window.cpp`, `linux/runner/my_application.cc`, `macos/Runner/MainFlutterWindow.swift`). No window plugin is used.

---

## 3. System Architecture

```sh
fonts/            # Inter Regular and SemiBold (SIL OFL 1.1), bundled as assets and loaded by google_fonts; next to MaterialIcons in the build
assets/icon/       # soundpad.svg: the app icon source, rendered by `task icons` to the PNGs next to it
slang.yaml         # slang settings: locales/*.i18n.json → lib/ui/core/localization/strings*.g.dart (generated, committed)
locales/           # <language>-<COUNTRY>.i18n.json per language (en-US, pt-BR); en-US is the base and fallback
lib/
├── main.dart                 # Bootstrap: logging (log file, unhandled errors), then the dependencies and fonts at once, runApp
├── config/
│   └── dependencies.dart     # loadDependencies: preferences, then the audio output, sounds folder and system shortcuts at once
├── domain/models/            # Pure data and the rules on it
│   ├── sound_item.dart       # SoundItem (value equality)
│   ├── category_tab.dart     # CategoryTab, rootCategoryName, sameLibrary
│   ├── names.dart            # foldName, compareNames, isValidSoundName
│   └── shortcut.dart         # Shortcut: a key combination in nativeapi's grammar (parse, text, label, isAllowed), keyNameOf
├── data/
│   ├── services/             # Stateless wrappers of the outside world
│   │   ├── audio/
│   │   │   ├── output_player.dart  # OutputPlayer (one player on one device), OutputDevice
│   │   │   └── mpv_player.dart     # MpvPlayer: OutputPlayer on libmpv (media_kit)
│   │   ├── hotkeys/
│   │   │   └── system_hotkeys.dart # HotkeyRegistrar, SystemHotkeys (nativeapi), NoHotkeys
│   │   ├── folders.dart      # Default sounds folder (XDG music directory) and opening a folder in the file manager
│   │   ├── library_scanner.dart    # Async disk scan: category discovery, audio/cover pairing
│   │   └── preferences.dart  # Saved language, theme, output device, monitoring and library folder
│   └── repositories/         # State and operations built on the services
│       ├── library/
│       │   ├── covers.dart   # Setting a cover from a file or URL: format sniffing, size limit, replacing old covers
│       │   ├── relocate.dart # Moving the library's contents to another folder
│       │   └── rename.dart   # Renaming a sound: moving the audio file and its covers
│       ├── playback/
│       │   └── audio_engine.dart   # AudioEngine: output and monitor players, one track at a time, volume/mute, position ticks
│       └── shortcuts/
│           ├── shortcuts_file.dart # shortcuts.yml reading/writing, libraryKey
│           └── hotkey_bindings.dart # HotkeyBindings: the bindings of a library, registered with the system
├── ui/
│   ├── app.dart              # SoundpadApp: owns the SettingsViewModel and applies it to MaterialApp
│   ├── core/                 # Shared by every screen
│   │   ├── localization/     # i18n.dart (shipped locales, context.t, native names, OS language matching) and strings*.g.dart (slang; never edit by hand)
│   │   ├── themes/           # theme.dart (Palette, radii, fonts, buildTheme) and pad_colors.dart (hashed placeholder colors)
│   │   └── widgets/          # drawn_icons.dart (wave, play, stop, WaveIcon), marquee.dart, field_decoration.dart
│   ├── home/
│   │   ├── view_model/       # home_view_model.dart (HomeViewModel), pad_action.dart (PadAction), status_error.dart (StatusError)
│   │   └── widgets/          # home_screen.dart (HomeScreen, pad menu, in-app shortcuts), sound_pad.dart (SoundPad, CoverImage), pad_layout.dart,
│   │                         # sidebar.dart, category_row.dart, search_box.dart, volume_controls.dart, empty_state.dart, bottom_bars.dart
│   ├── pad_menu/widgets/     # The pad menu's dialogs: cover_dialog, rename_dialog, shortcut_dialog, delete_dialog
│   └── settings/
│       ├── view_model/       # settings_view_model.dart (SettingsViewModel)
│       └── widgets/          # settings_screen.dart (SettingsScreen), move_library_dialog.dart
└── utils/
    ├── format.dart           # formatDuration, formatPosition, progressFraction
    ├── io.dart               # FileSystemException.detail: the system's description of a failure, for the user
    └── logging.dart          # The log file: its folder per system, record format, appending through an IOSink
testing/fakes/     # Fakes shared by the tests: FakePlayer (OutputPlayer), FakeRegistrar (HotkeyRegistrar)
test/              # Mirrors lib/: unit tests per library, widget tests of the screens and a smoke test of the whole app (ui/app_test.dart);
                   # flutter_test_config.dart loads the fonts first, changelog_test.dart checks CHANGELOG.md
windows/ linux/ macos/  # Platform runners (window title and size live here); windows/installer/ holds the Inno Setup script
```

### Architectural Principles

The layout follows the [Flutter architecture guide](https://docs.flutter.dev/app-architecture): MVVM, with a `ui` layer (a view and a view model per feature), a `data` layer (repositories over services) and `domain` models shared by both. Views render what their view model holds and report intent; view models call repositories; repositories call services; services wrap the outside world (libmpv, nativeapi, the disk, HTTP, shared_preferences) and hold no state. A layer never reaches past the one below it, except that widgets may read `domain` models and listen to a repository's `ValueListenable` (as `VolumeControls` does).

1. **Separation of Concerns**
   - `domain/models`: pure domain data. Must not import Flutter, audio or I/O packages, with one exception: `shortcut` takes its key names from nativeapi's accelerator grammar (`isKeyName`) and builds a `Shortcut` from a Flutter `KeyEvent` (`fromKeyEvent`, `keyNameOf`). `names` holds the name rules shared by sorting, search and renaming: `foldName` (lowercase, Latin diacritics removed), `compareNames` (natural order: case and accents ignored, digit runs by value, so `sound 2` < `sound 10`) and `isValidSoundName` (Windows' rules on every system: no `\ / : * ? " < > |`, control characters, trailing dot or space, or reserved names such as `CON`).
   - `data/repositories/playback/audio_engine`: owns the audio output and plays one track at a time. Exposes `play`, `stop`, `setVolume`, `setMuted`, `setMonitorVolume`, `setMonitorMuted`, `currentPath`, `isPlaying`, `volume`, `isMuted`, `monitorVolume`, `isMonitorMuted`, `progress`, `outputDevice`, `outputDevices()`, `setOutputDevice` (throws `AudioDeviceException`), `monitoring`, `setMonitoring`, `monitorActive` and `levels` / `monitorLevels` (each player's volume and mute as a `ValueListenable<VolumeLevels>`, notified apart from the engine). It drives two `OutputPlayer`s (`data/services/audio`: `MpvPlayer` on media_kit, or `FakePlayer` from `testing/fakes` through `AudioEngine.withPlayers`): the output, on the chosen device, and the monitor, on the system default (`setDevice(null)`). While a device is chosen (`outputDevice` is not `null`) and `monitoring` is on, every `play` opens the file on both and stop applies to both, while each has its own volume and mute (the output's is the remote one, heard on the chosen device; the monitor's the local one, heard by the user); so the user hears what goes into a virtual cable without the system's "Listen to this device". Choosing the device that is also the system default plays the sound twice there: the system default entry is the one for the user's own speakers. Failures of the output player end playback; the monitor's are only logged. Devices come from the output player as `OutputDevice` (`id`, `name`). Mute is separate from volume, so unmuting restores the previous level. Volumes are not saved. `AudioEngine.disabled()` builds an engine without output for tests. The engine is created by `loadDependencies` (`config/dependencies`) through `AudioEngine.start(outputDevice: .., monitoring: ..)`, after the preferences load, and passed to `SoundpadApp`.
   - `data/services/library_scanner`: all filesystem reads, asynchronous. `scanLibrary` lists the category folders concurrently (`Future.wait`) and returns the categories (the root category first, when the library holds loose audio files, then the folders, with their sounds, in `compareNames` order), or `null` when the library folder cannot be read (the app then keeps its current library). `HomeViewModel` replaces its library only when `sameLibrary` says it differs.
   - `ui/home/widgets/pad_layout`, `utils/format`, `ui/core/themes/pad_colors`, `ui/core/widgets/drawn_icons`: stateless layout math, formatting and painting helpers (`calculateComfortableSide`, `fitSquareToWidth`, `coverDecodeSize`, constants such as `padSpacing`; `formatDuration`, `formatPosition`, `progressFraction`; `padColors`; `paintWave` / `paintPlayIcon` / `paintStopIcon`, `WaveIcon`).
   - `ui/*/widgets`: widgets render the state they are given and report intent through callbacks. They never touch the engine or the disk themselves (except `VolumeControls`, which listens to `levels` and `monitorLevels` and calls the engine's volume and mute setters: one control for the output, or two side by side, remote then local, while `monitorActive`; `HomeScreen` passes `compact` when the top bar is narrower than `volumeControlsFullWidth`, which shortens the sliders and shows the percentage only while dragging).
   - `ui/core/themes/theme`: the `Palette` of each theme (`Palette.dark`, `Palette.light`), `radius` / `radiusCard`, the fonts (`loadFonts()`, `familyOf(weight)`, `fontFamily` for Regular, `semibold(size)`) and `buildTheme(brightness)`. Read colors with `Palette.of(context)`.
   - `ui/core/localization/i18n`: language selection and access to the texts. `supportedLocales` / `availableLocales()` list the shipped locales (from slang's `AppLocale`; the latter fallback first), `translationsOf(locale)` builds (once) the slang `Translations` of the closest shipped locale, `context.t` reads those of the locale the `MaterialApp` shows (so widgets rebuild on a language change), `nativeName` reads each one's `languageName`, `detect` picks the first OS language with a locale (exact tag, then language code).
   - `data/services/preferences`: reads and writes the language, theme, output device, monitoring and library folder. `Preferences.none()` never saves, for tests.
   - `data/repositories/library/covers`: sets a cover from a `CoverSource` (`parseCoverSource` reads the dialog's field as a URL, a `file:` URI or an absolute path; `setCover` dispatches to `setCoverFromFile` or `setCoverFromUrl`, the latter through `dart:io` `HttpClient`). The format comes from the first bytes (`sniffImageExtension`), never the name or `Content-Type`; covers are capped at `maxCoverBytes` (20 MB) and downloads at `downloadTimeout`. The new cover is written as `covers/<audio stem>.<ext>` and every other image with that stem there is removed. Failures throw `CoverException` with a `CoverProblem`, shown as `CoverError`.
   - Shortcuts: `domain/models/shortcut` holds `Shortcut` (a key name and modifiers, compared without regard to case; `parse` / `text` for the file and `nativeapi`, `label(platform)` for display, `isAllowed`: a modifier is required except for F-keys and the numeric keypad). `data/repositories/shortcuts/shortcuts_file` converts `shortcuts.yml` (`parseShortcutsFile` / `writeShortcutsFile`), keyed in memory by library path (`category/file`, `libraryKey`). `data/repositories/shortcuts/hotkey_bindings` holds `HotkeyBindings` (a `ChangeNotifier`), which rereads the file in each sync pass (`reload`, which skips unchanged contents, and a read started before `switchLibrary`), saves on `bind` / `move`, registers through a `HotkeyRegistrar` (`data/services/hotkeys/system_hotkeys`: `SystemHotkeys`, or `NoHotkeys` / `FakeRegistrar` for tests) and records refused shortcuts in `failures`. `pause` / `resume` turn them off while the dialog records keys. A shortcut moves to the sound it is bound to last; renames move it and deletes remove it.
   - `data/services/folders`: resolves the default library folder from the environment and `user-dirs.dirs` (pure `musicDirectory` / `parseMusicDir`, tested without I/O) and opens a folder with `explorer` / `open` / `xdg-open` (`openFolder`, which throws `ProcessException`).
   - `data/repositories/library/relocate`: `moveLibrary(from, to)` moves every top-level entry of the library (categories, root sounds, `covers/`, `shortcuts.yml`; the system's own `desktop.ini`, `.DS_Store` and `Thumbs.db` stay) into another folder, created if missing: a rename, or a copy then a delete across drives. It refuses a folder that `overlaps` the library (`RelocateProblem.nested`) and a name the target already has, compared without regard to case (`exists`), before moving anything, and puts back what moved when one entry fails (`failed`). Failures throw `RelocateException`.
   - `data/repositories/library/rename`: `renameSound` keeps the extension, allows a change of case only, refuses a name another file has (`RenameProblem.exists`) and renames the sound's covers too, replacing an orphan cover that already had the new name. Callers check the name with `isValidSoundName` first. Failures throw `RenameException`, shown as `RenameError`; its `renamedTo` holds the new path when the audio file moved but a cover did not, so the shortcut still follows the sound.
   - `ui/settings`: `SettingsViewModel` holds the language, theme and library folder (`library`, `defaultLibrary`, `setLibrary(folder, move: ..)`, which stops playback, moves through `relocate` when asked and throws `RelocateException`), switches the output device and monitoring on the engine, and saves all five through `Preferences` on every change; `SettingsScreen` is the full-window route that edits them (theme: system / light / dark; audio output, a menu of the connected devices read each time it opens, with its failure shown under it, and the "Hear it here" monitoring switch; language, a menu of the shipped locales, each with its country's flag; the sounds folder, with Open folder, Change folder… (the system folder picker, `getDirectoryPath`, then `MoveLibraryDialog` when the library holds anything) and Use the default folder, whose failures show under them, since the status bar is hidden behind the page). Both the app root and the screen listen to the same view model, so an open screen follows its own changes.
   - Dialogs: `ui/pad_menu/widgets` holds the dialogs the pad menu opens (`CoverDialog`, `RenameDialog`, `ShortcutDialog`, `DeleteDialog`) and `ui/settings/widgets` the settings screen's `MoveLibraryDialog`; their text fields share `fieldDecoration` (`ui/core/widgets`). Each pops its answer (a `CoverSource`, a name, `(shortcut: ..)`, `true`, a `LibrarySwitch`) and its caller acts on it.
   - `ui/app` and `ui/home`: `SoundpadApp` owns the `SettingsViewModel` and applies it to `MaterialApp`. `HomeViewModel` holds the library, selection, search, status error and the sync timer, follows `SettingsViewModel.library` (on a switch it clears the library shown, moves the shortcuts over with `switchLibrary` and starts again on the new folder, dropping a sync pass that read the old one) and carries out pad actions (`play`, `stop`, `delete`, `rename`, `replaceCover`, `bindShortcut`). `HomeScreen` creates and disposes it, draws it, shows the dialogs and turns clicks and menu entries into `PadAction`s. `config/dependencies` builds the services and repositories `main` hands to `SoundpadApp`.

2. **UI Isolate**
   - **Never block the UI isolate.** Disk scanning uses async `Directory.list` and runs at most once at a time (`HomeViewModel`'s `_syncing` guard), every `syncInterval` (500 ms). A sync asked for by an action (rename, delete, cover) while a pass runs sets `_resync`, so another pass follows; timer ticks are just skipped. Polling stops while the window is hidden or paused (`AppLifecycleListener`) and resumes, with an immediate pass, when it shows again. **List each directory exactly once** per pass and pair covers through an in-memory map: a pass lists the library (which also yields the root sounds and its `covers/`), each category and each category's `covers/` folder. Never `stat` or list per file.
   - If the library grows large enough to cause jank, move scanning to an isolate (`Isolate.run`) or a file watcher instead of shortening the interval.

3. **Deferred Mutations**
   - Widgets never mutate the library or the engine while building. User intent becomes a `PadAction` value (`PlayAction`, `StopAction`, `AskDeleteAction`, `AskCoverAction`, `AskRenameAction`, `AskShortcutAction`) applied by `HomeScreen._apply` from event callbacks and menu results, which asks through a dialog when the action needs an answer and hands the rest to `HomeViewModel`.
   - Pass existing lists to widgets. Never copy whole collections just to satisfy a widget's API.

4. **Resource-Conscious Rebuilds**
   - Flutter only paints when something changes; keep it that way. Nothing runs every frame at rest.
   - `AudioEngine` notifies its listeners only when a track starts or stops or the output device or monitoring change; volume and mute go to `levels` and `monitorLevels`, so dragging the volume slider rebuilds `VolumeControls` alone. `HomeViewModel` keeps the visible sounds (`visibleSounds`, keyed by library, selection and search) and `HomeScreen` their measured pad side (`_preferredSide`, keyed by that list and the text scale) until they change, so a rebuild does not lay out every title again.
   - `Marquee` measures its text only when its text, style, width or `active` change, not on every frame of the pad's hover fade. The position is published separately on `progress` (a `ValueListenable`) every `playbackTick` (50 ms), **only while a track plays**. Only the playing pad and the now-playing bar listen to it.
   - Animations must be opt-in. The title `Marquee` runs a `Ticker` **only while its pad is hovered or playing and the title overflows**; idle pads show truncated text with `…`. Hover fades use `TweenAnimationBuilder` (`hoverFade`, 120 ms).

---

## 4. Development Standards & Conventions

### 4.1 Code Style & Documentation

- **Language**: code, comments, library docs (`library;` with `///`), member docs (`///`) and commit messages are written in clear, concise English following [Effective Dart: Documentation](https://dart.dev/effective-dart/documentation). `public_member_api_docs` is on.
- **Changelog and versions**: `CHANGELOG.md` follows Keep a Changelog 1.1.0 and the `pubspec.yaml` `version` Semantic Versioning 2.0.0, tagged `v<version>`; what MAJOR / MINOR / PATCH mean for this app and the release steps are in `CONTRIBUTING.md` (Versioning, Releasing). Every user-visible change (`feat`, `fix`, `!`) adds a line for users under `## [Unreleased]` in the same commit, in Added / Changed / Deprecated / Removed / Fixed / Security. `test/changelog_test.dart` checks the version, the headings (`## [x.y.z] - YYYY-MM-DD`, newest first), the section kinds and the links; `task notes` prints a version's section, which the Release workflow uses as the release notes.
- **Commits**: Conventional Commits prefixed with an emoji, e.g. `✨ feat(app): add global search`. Follow the agent skill `.agents/skills/conventional-commits-emoji/SKILL.md` (generic workflow and emoji table) together with `project.md` next to it (this repository's scopes, checks and exclusions).
- **Formatting**: run `dart format .`. The page width is 120, set under `formatter:` in `analysis_options.yaml`. Keep imports ordered dart / package / relative (`directives_ordering`).
- **Error Handling**
  - No `!` on values that come from user input, disk I/O or the audio backend; handle `null` instead. Never swallow errors silently: catch, log, and surface if the user should know.
  - Errors the user should know about (failed delete, failed folder creation) go to `HomeViewModel.statusError` as a `StatusError` subclass, shown in the dismissible bottom status bar, **and** to the log.
  - Fire-and-forget futures are wrapped in `unawaited(..)` (`unawaited_futures` is on) and must handle their own errors.
- **Logging**: use `package:logging` with one `Logger` per library (`Logger('scanner')`), forwarded in `main` to `dart:developer` `log` and to the log file (`utils/logging`: `soundpad.log` in `%LOCALAPPDATA%\Soundpad\logs`, `~/Library/Logs/Soundpad` or `$XDG_STATE_HOME/soundpad`, set aside as `soundpad.1.log` past 1 MB), since `dart:developer` logs go nowhere in release builds. `main` also logs what `FlutterError.onError` and `PlatformDispatcher.onError` receive. Never use `print` / `debugPrint`.

### 4.2 UI & Layout Rules

- **Square pads**: pads are custom widgets (`SoundPad`), not buttons. Size is always width == height. `calculateComfortableSide` picks a preferred side from the average title width (clamped 110–190), and `fitSquareToWidth` returns the column count and stretched side so whole columns fill the width; the grid is a lazy `GridView.builder`.
- **Pad layers** (in order): cover image or hashed `padColors` fill → hover/press tint → center icon (wave at rest on placeholders, play on hover, stop and elapsed time in `accent` while playing; a dark round badge behind it on covers) → title scrim (covers only) → title (truncated or marquee) → progress strip (while playing) → shortcut chip (top right, when bound; struck through in `danger` when the system refused it) → border (the palette's `accent` while playing).
- **Colors and shapes**: never hardcode colors in widgets or panels. Read them from `Palette.of(context)` (`accent`, `panel`, `textMuted`, ...) and use `radius` / `radiusCard` for corners. A new color goes into `Palette` with a value for **both** themes (and into `copyWith` / `lerp`). The only exceptions are scrims and shadows over images (`Colors.black.withValues(..)`), white text over covers, and the hashed placeholder colors.
- **Fonts**: Inter is the app font, in `fonts/` at the project root (Flutter's convention, where the build also puts MaterialIcons), listed under `assets:` in `pubspec.yaml` and loaded by `google_fonts` with fetching off (see §2). Only Regular (400) and SemiBold (600) ship (`shippedWeights`), so never request another weight, an italic or a family that is not bundled (such as `'monospace'`): it would be simulated or fail to load. Use `semibold(size)` for titles and emphasis and `fontFamily` (Regular) for styles outside the theme; never change only the weight of a style. `buildTheme` moves Material's text theme to the shipped weights (its Medium labels become SemiBold) and gives each style the family of its weight, and Material 3 menu items take `popupMenuTheme.labelTextStyle`, not `textStyle`. `test/ui/core/themes/theme_test.dart` checks both, and that `shippedWeights` matches the files in `pubspec.yaml`; adding a font file means updating it. Prefer Material icons or the drawn icons in `ui.dart` over emoji.
- **Text metrics** come from `TextPainter` with the context's `TextScaler`.
- **Clipping**: pads clip to their rounded rect (`ClipRRect`); the marquee clips to its box (`ClipRect`).
- **Accessibility**: custom widgets wrap themselves in `Semantics(button: true, label: ..)` (plus `selected` where it applies) and show `SystemMouseCursors.click` when clickable. Icon-only buttons have a `tooltip`.
- **Destructive actions require confirmation**: deleting a file goes through `AskDeleteAction` and the confirmation dialog. Never delete straight from a context menu.
- **Keyboard shortcuts**: `Ctrl+F` (`⌘F` on macOS) focuses search, `Ctrl+,` (`⌘,`) opens the settings, `Esc` clears the search or else stops playback. They are handled by `HomeScreen._onKey`, a `HardwareKeyboard` handler, so they work wherever the focus is (also after clicking a pad) and are ignored while a dialog or menu (another route) is open. Keep new in-app shortcuts there; system-wide shortcuts bound to sounds live in `data/repositories/shortcuts`. The settings page is such a route: it closes itself on `Esc` through `CallbackShortcuts`.
- **Search** filters by name across **all** categories, ignoring case and accents (`foldName`: `cabeca` finds `Cabeça`); the sidebar then highlights no category, and clicking one clears the search.
- **Internationalization**: texts use [slang](https://pub.dev/packages/slang) 4.19, Dart-only (`flutter_integration: false`, `locale_handling: false`: no global `LocaleSettings`; the app's locale stays in `SettingsViewModel`). Never hardcode user-facing text. Add the text to `locales/en-US.i18n.json` with an `@<key>` description next to it and to **every** other `locales/<language>-<COUNTRY>.i18n.json` (files are named with the country code, such as `pt-BR`), run `task i18n`, then read it with `context.t.<area>.<key>` (`context.t.delete.body(fileName: name)`). Texts are grouped by area (`topBar`, `sidebar`, `settings`, `playback`, `rename`, `shortcut`, `cover`, `delete`, `empty`, `errors`; `languageName` stays at the top) with camelCase keys. Parameters use braces (`{name}`), typed when not text (`{maxMb: int}`); slang turns them into named arguments. Automatic plural detection is off: mark plurals with `(plural)` on the key (see slang's docs). `test/ui/core/localization/i18n_test.dart` fails when a locale misses a text or uses different parameters. Store errors unformatted (`StatusError.message(Translations)`) so they follow language changes. Log messages stay in English. Optionally, slang's MCP server (`slang_mcp`, a dev dependency) lets an LLM fill in missing translations; it is local and can be used as `dart run slang_mcp`: see `CONTRIBUTING.md` and <https://pub.dev/packages/slang#-mcp-server>.

### 4.3 Filesystem & State Synchronization

- **Saved preferences**: only the language (`language`, a locale tag such as `pt-BR`) theme (`theme`: `dark` / `light` / `system`) output device (`outputDevice`, the device's description; absent for the system default) monitoring (`monitor`, a bool; absent for on) and library folder (`library`, an absolute path; absent for the default) are persisted, through `shared_preferences`. They are read at startup by `loadDependencies` (`Preferences.load`) and written as soon as the user changes them. A saved value that no longer matches (e.g. a removed locale) is ignored; a saved output device that is not connected falls back to the system default for that run but stays saved. The window geometry is not saved.
- **Graceful desynchronization**: files can be renamed, moved or deleted externally at any time.
- Each sync pass rescans every category directory, so dead references disappear on the next pass. Images that fail to load fall back to the placeholder color (`errorBuilder`).
- **Selection is tracked by name**: after a sync, the selected category is restored by name, never kept as a raw index that can drift when folders are added or removed.
- If the playing file is deleted or renamed through the app, stop playback first: the output streams it from disk and keeps it open.
- Covers are shown through `CoverImage` (in `ui/home/widgets/sound_pad`), which decodes the file so its **shorter** side matches the pad's physical size (`coverDecodeSize`, never upscaled): large pictures are not decoded at full resolution, and wide or tall ones still fill the square sharply with `BoxFit.cover` (a `cacheWidth` alone would leave a wide picture short and blurry). When the app replaces a cover it clears the image cache and bumps `HomeViewModel.coverRevision`, part of the `CoverImage` key, so a file rewritten under the same name is decoded again.

---

## 5. Build & Tooling

- **Windows** builds need Visual Studio 2022 or newer with the "Desktop development with C++" workload. **Linux** builds need GTK 3, X11, XInput and libmpv development files (`libgtk-3-dev libx11-dev libxi-dev libmpv-dev`), and the app needs `libmpv` at run time. **macOS** builds need Xcode.
- On Windows and macOS, `media_kit_libs_audio` downloads a prebuilt audio-only libmpv during the first build and bundles it, so the app needs no audio library installed there; it adds about 5 MB to the installer and the zip. On Linux the app uses the system's libmpv.
- `Taskfile.yml` holds command shortcuts ([Task](https://taskfile.dev)): `task dev [TARGET=..]` (`flutter run` with hot reload), `task check` (format, analyze, test), `task release [TARGET=windows|linux|macos]` (optimized, obfuscated release with its symbols in `build/symbols`; on Windows and Linux it then deletes `flutter_assets/packages/media_kit`, the hls.js that only media_kit's web player loads, while macOS keeps it because its bundle is signed during the build), `task package` (the release for this system, then its downloads in `build/dist`, named after the pubspec `version`: on Windows `windows/installer/soundpad.iss` through Inno Setup's `iscc` and a portable zip through Windows' `tar.exe`, on Linux an xz tarball of the bundle, on macOS a zip of `soundpad.app` through `ditto`; `package:windows` (or `package:windows:portable` / `package:windows:installer` alone) / `package:linux` / `package:macos` repack the last release, and each runs only on its own system), `task notes [VERSION=..]` (prints that version's `CHANGELOG.md` section, by default the pubspec one, and fails without it), `task icons` (renders `assets/icon/soundpad.svg` and runs `icons_launcher`; needs Inkscape) and `task clean`. Keep it in sync when these commands change. Task runs commands through its built-in `sh` interpreter on every system, so write them in POSIX shell syntax.
- `.github/workflows/release.yml` runs `task check` (and, on a tag, `task notes`), then `task package` on `windows-2025`, `ubuntu-24.04` and `macos-26-intel` (Intel: the arm64 macOS runners were left unacquired in queue; the app is universal either way), checking on macOS that every binary of the universal `soundpad.app` holds `x86_64` and `arm64` (`lipo -archs`), and uploading each package as an artifact of its own, unzipped (`archive: false`, named after the file; the draft job downloads them with `skip-decompress`), and `build/symbols` per system: by hand (`workflow_dispatch`), or on a `v*` tag, which must match the pubspec `version` and also drafts a GitHub release with the packages and the version's changelog section as notes. Its `FLUTTER_VERSION` follows the toolchain (§2); the check fails when `task check` leaves the work tree changed; Linux packages are those of the build requirements, installed with `--no-install-recommends` by `.github/actions/linux-packages`, which caches their `.deb` files (key: image, architecture, package list, image version) so the Linux package job reuses the check's download; and Inno Setup is preinstalled on the Windows image (only put on the `PATH`). On Windows without Git's tools Task uses its built-in `cp`, which refuses several sources at once, so copy one file per `cp`.
- `lib/ui/core/localization/strings*.g.dart` are generated from `locales/` by `task i18n` (`dart run slang`, configured in `slang.yaml`) and committed. Regenerate them after every change to `locales/`; `task check` does it first.
- `sounds/` holds local, third-party audio. Do not add new media to version control without the maintainer's approval.

---

## 6. Verification Checklist Before Submitting Code

- [ ] `pubspec.yaml` / `pubspec.lock` reviewed; every API used matches the resolved package versions (see §2 notes) and none is deprecated.
- [ ] `dart format --output=none --set-exit-if-changed .` passes.
- [ ] `flutter analyze` reports **no issues**.
- [ ] `flutter test` passes.
- [ ] No unchecked `!` on values from user input, disk I/O or the audio backend; no silently ignored errors.
- [ ] Mutations happen in callbacks through `PadAction`s, never during build; no copying of whole collections.
- [ ] Nothing ticks at rest; any new animation runs only while it is visibly needed.
- [ ] Destructive actions confirmed; failures surfaced in the status bar and logged.
- [ ] UI changes checked by running the app (`flutter run -d windows|linux|macos`), in both light and dark themes.
- [ ] All new public classes, functions and members carry English doc comments.
- [ ] User-visible changes have a line under `## [Unreleased]` in `CHANGELOG.md`.
- [ ] New user-facing text added to every `locales/<language>-<COUNTRY>.i18n.json` with the same parameters, `task i18n` run, and checked in each language.
