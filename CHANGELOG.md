# Changelog

All notable changes to Soundpad are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html). See [Versioning](CONTRIBUTING.md#versioning) for what each part of the version means for Soundpad.

## [Unreleased]

### Added

- **Settings → Change folder…** picks another folder for the sounds library, and can move the current categories, sounds, covers and shortcuts into it. **Use the default folder** switches back to the `Soundpad` folder in Music.

## [0.1.0] - 2026-12-07

### Added

- A soundboard for Windows, Linux and macOS: every folder in the sounds library becomes a category in the sidebar and every MP3, WAV, OGG or FLAC file in it a square pad. Files placed straight in the library are listed under **General**.
- The library is a `Soundpad` folder in the music folder, created when missing and kept in sync with the disk, so files added, renamed or deleted outside the app show up on their own.
- Pad covers: an image in the category's `covers` folder with the sound's name, or one set from the pad's menu by pasting a URL or a file path or picking a file.
- Renaming and deleting a sound from its pad's menu, deleting only after a confirmation.
- System-wide keyboard shortcuts for sounds, recorded from the pad's menu and saved in `shortcuts.yml`, which can also be edited by hand. Pressing a shortcut again stops its sound.
- Search across every category, ignoring case and accents.
- A choice of audio output device, such as a virtual cable, with **Hear it here** to hear the sounds on the default device too, each with its own volume and mute.
- Settings for the theme (system, light or dark), the language (English or Portuguese), the audio output and the sounds folder.
- Keyboard shortcuts in the app: `Ctrl+F` searches, `Ctrl+,` opens the settings (`⌘F` and `⌘,` on macOS) and `Esc` clears the search or stops the sound.
- A log file, to find out what went wrong.
- Downloads: a Windows installer and portable zip, a Linux tarball and a macOS zip.

[Unreleased]: https://github.com/AndreAugustoDev/soundpad/compare/v0.1.0...HEAD
[0.1.0]: https://github.com/AndreAugustoDev/soundpad/releases/tag/v0.1.0
