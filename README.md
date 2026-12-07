# 🎛 Soundpad

A simple soundboard for your desktop (Windows, Linux and macOS). Put your audio files in folders and play them with one click from a grid of pads.

## What it does

- **Your folders become categories.** Each folder inside your sounds folder is a category, and each audio file in it becomes a pad. Files placed straight in the sounds folder work too: they show up as **General**, or fill the window by themselves when there are no folders.
- **Pads can have pictures.** Right-click a pad, choose **Set image…**, and paste an image's web address or click the folder to pick a file. Or put an image with the sound's name in the category's `covers` folder, like `memes/airhorn.mp3` and `memes/covers/airhorn.png`. Pads without one get their own color.
- **Sounds can have keyboard shortcuts.** Right-click a pad, choose **Set shortcut…** and press the keys. The shortcut works in every app, even while Soundpad is in the background.
- **Changes show up on their own.** Add, rename or delete files while the app is open; the pads update in a moment.
- **Find any sound fast** with search across every category, ignoring case and accents.
- **See what's playing**, with the elapsed and total time.
- **Volume and mute** controls. Unmuting brings back your previous volume.
- **Pick the audio output**, including a virtual cable, to play sounds into calls and games as if they came from a microphone. You still hear them: while another output is chosen, Soundpad also plays them on your speakers or headphones (**Settings → Audio → Hear it here**), with no need for the system's “Listen to this device”.
- **Light and dark themes**, or follow your system's. Soundpad remembers your choice.
- **English and Portuguese.** Soundpad starts in your system's language and can be switched in **Settings**. The language you pick is kept for next time.

## Getting started

No downloads are published yet, so Soundpad has to be built from source; see [Building and contributing](CONTRIBUTING.md). On Windows, the build can be packed as an installer (`soundpad-<version>-windows-x64-setup.exe`) or a portable zip (`soundpad-<version>-windows-x64-portable.zip`, extract it anywhere and run `soundpad.exe`). On Linux, Soundpad plays audio through the system's libmpv (`libmpv2` on Debian and Ubuntu).

The first time it opens, Soundpad creates an empty `Soundpad` folder inside your **Music** folder (on Linux, the music folder set in `~/.config/user-dirs.dirs`, or `$XDG_MUSIC_DIR`). Open it from **Settings → Open folder** and fill it like this:

```text
Soundpad/
├── bell.mp3
├── covers/
│   └── bell.png
├── memes/
│   ├── airhorn.mp3
│   ├── sad-trombone.ogg
│   └── covers/
│       └── airhorn.png
├── music/
│   └── intro.flac
└── shortcuts.yml
```

- Sounds go **directly in `Soundpad/`** (the **General** category) or **inside a category folder**. Files in folders inside a category are not shown, and with no category folders at all the sidebar lists none. Each `covers` folder only holds the pictures of the sounds next to it, so it is never a category.
- Supported sounds: **MP3, WAV, OGG, FLAC**.
- Supported pictures: **PNG, JPG, JPEG, WEBP**, up to 20 MB.
- `shortcuts.yml` holds the keyboard shortcuts: the sounds placed directly in `Soundpad/` first, then one block per category. The app writes it, and you can edit it by hand:

  ```yaml
  bell.mp3: Ctrl+Alt+0
  memes:
    airhorn.mp3: Ctrl+Alt+1
  music:
    intro.flac: F9
  ```

  Use `Ctrl`, `Alt`, `Shift` or `Meta` (the Windows, Command or Super key) with one key, such as `A`, `1`, `F9`, `Num5`, `Space`, `Up` or `PageUp`. F1–F24 and the numeric keypad (`Num0`–`Num9`, `NumAdd`, ...) also work alone.

## How to use

| To…              | Do this                                                                      |
| ---------------- | ---------------------------------------------------------------------------- |
| Play a sound     | Click its pad. Clicking another pad switches to it.                          |
| Stop             | Click the playing pad again, click **Stop**, or press `Esc`.                 |
| Search           | Press `Ctrl+F` (`⌘F` on macOS) and type. `Esc` clears the search.            |
| Add a picture    | Right-click its pad, choose **Set image…**, then paste a URL or click the 📁.  |
| Rename a sound   | Right-click its pad and click its name (the ✏️ next to it).                  |
| Add a shortcut   | Right-click its pad, choose **Set shortcut…** and press the keys. Pressing them in any app plays the sound, or stops it if it is playing. A shortcut shown struck through on the pad is taken by another app. |
| Delete a sound   | Right-click its pad and choose **Delete file…**. You'll be asked to confirm. |
| Open settings    | Click **Settings** at the bottom of the sidebar, or press `Ctrl+,` (`⌘,`).  |
| Play into a mic  | Install a virtual cable such as VB-CABLE, pick **CABLE Input** in **Settings → Audio**, and choose **CABLE Output** as the microphone in your call or game. You hear the sounds on your default device too, unless you turn off **Hear it here**. |
| Change the theme | In **Settings**, pick System, Light or Dark.                                 |
| Mute             | Click 🔊 / 🔇 next to the volume slider.                                       |

> [!CAUTION]
> Deleting a sound from Soundpad removes the file from your computer for good. It does not go to the Recycle Bin or Trash.

## License

Soundpad is free and open source, available under either the [MIT License](LICENSE-MIT) or the [Apache License 2.0](LICENSE-APACHE), at your option.

The bundled [Inter](https://rsms.me/inter/) font is licensed under the [SIL Open Font License 1.1](assets/fonts/Inter-LICENSE.txt).
