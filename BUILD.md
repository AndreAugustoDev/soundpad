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
| `task i18n` | Generates `lib/ui/core/localization/strings*.g.dart` from `locales/` with slang |
| `task release` | Optimized, obfuscated release build for this system (`task release TARGET=linux` to pick one). The debug symbols go to `build/symbols`, outside the bundle; keep them for each shipped version to decode crash stack traces with `flutter symbolize`. On Windows and Linux it also drops media_kit's `hls.js` (366 KB), an asset only its web player uses; the macOS bundle keeps it, since Xcode signs the bundle during the build |
| `task package` | `task release` for this system, then its downloads in `build/dist` (see [Packaging](#packaging)) |
| `task notes` | Prints the [changelog](CHANGELOG.md) section of the pubspec version (`task notes VERSION=1.2.0` for another), which becomes the release notes; fails when there is none |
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

## Packaging

`task package` makes the release for the system it runs on (Flutter does not cross-compile desktop apps) and packs it in `build/dist`, named after the `version` in `pubspec.yaml` without the build number. Keep `build/symbols` for each shipped version. Each system's packing task also repacks the last release on its own, without building it again.

Wherever it is installed or extracted, the app keeps its library in a `Soundpad` folder inside the XDG music directory (`$XDG_MUSIC_DIR`, then `user-dirs.dirs`, then `~/Music`) and creates it if it is missing, and its settings in the user profile, so none of the packages below need write access to their own folder.

### On GitHub

The [Release workflow](.github/workflows/release.yml) runs `task check`, then `task package` on Windows, Linux (Ubuntu 24.04, x64) and macOS runners, with the Flutter version pinned in it:

- **By hand**, from **Actions › Release › Run workflow** on any branch: each package comes out as an artifact of its own, as is (the installer, the portable zip, the tarball and the macOS zip), and each system's `build/symbols` as a zipped one.
- **On a version tag**, e.g. `git tag v0.2.0 && git push origin v0.2.0`: the same, plus a **draft** GitHub release with the packages and the version's section of [`CHANGELOG.md`](CHANGELOG.md) as notes (`task notes` prints it), to review and publish on GitHub. The tag has to match the `version` in `pubspec.yaml` and the changelog has to have that version, or the run fails before building. The steps are in [Releasing](CONTRIBUTING.md#releasing).

The check fails when `task check` leaves files changed (translations not regenerated, a stale `pubspec.lock`): commit what it generates. On Linux the build requirements are installed with `--no-install-recommends` through [a local action](.github/actions/linux-packages/action.yml) that keeps their `.deb` files in the Actions cache, so the Linux package job reuses what the check downloaded.

On macOS the run also checks with `lipo` that every binary in `soundpad.app` holds both `x86_64` and `arm64`, so the one zip serves Intel and Apple silicon Macs.

Keep the symbols artifacts of every published version: they expire with the run (90 days by default).

### Windows

On Windows, `task package` makes two downloads:

- `soundpad-<version>-windows-x64-setup.exe`: an installer made by Inno Setup from [`windows/installer/soundpad.iss`](windows/installer/soundpad.iss), in English or Portuguese. It installs for the current user without administrator rights (or for all users, if chosen), adds a Start menu entry and optionally a desktop one, and registers an uninstaller. Keep its `AppId`: upgrades and the uninstaller find the app by it.
- `soundpad-<version>-windows-x64-portable.zip`: a `Soundpad` folder to extract anywhere and run `soundpad.exe` from. Settings still go to the user profile (`%APPDATA%`), as with the installer.

The installer needs [Inno Setup](https://jrsoftware.org/isinfo.php) 6.3 or newer, with `iscc` on the `PATH` (`winget install JRSoftware.InnoSetup`, then add its folder). `task package:windows` makes both from the last release, and `task package:windows:portable` and `task package:windows:installer` make each one.

### Linux

On Linux, `task package` makes `soundpad-<version>-linux-x64.tar.xz` (`arm64` on ARM), and `task package:linux` makes it from the last release. It holds a `Soundpad` folder with the release bundle (the `soundpad` executable, `lib/` and `data/`, which also holds the window icon) and the licenses, to extract anywhere and run `soundpad` from.

The app links the system's libmpv and GTK 3, so the machine that runs it needs them installed (on Debian / Ubuntu, `libmpv2` and `libgtk-3-0`). Build on the oldest distribution you want to support: the bundle only runs where glibc is at least as new as on the build machine.

### macOS

On macOS, `task package` makes `soundpad-<version>-macos.zip`, and `task package:macos` makes it from the last release. It holds `soundpad.app`, a universal app for Intel and Apple silicon Macs (macOS 12 or newer) with libmpv inside, zipped by `ditto` so that the bundle keeps its symlinks and attributes.

This app is neither signed with a Developer ID nor notarized, so Gatekeeper blocks it on other Macs until the user allows it in **System Settings › Privacy & Security**. To ship it without that warning, sign it in Xcode with a Developer ID certificate (keeping both `.entitlements` files), notarize it with `xcrun notarytool` and staple the ticket with `xcrun stapler`.
