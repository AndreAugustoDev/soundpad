# Building Soundpad

This guide is for building Soundpad from source and packaging it. For what the app does and how to use it, see the [README](README.md); for working on its code, see [Contributing](CONTRIBUTING.md).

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
