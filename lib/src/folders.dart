/// Where the sounds library lives by default, and showing it in the system file manager.
///
/// The default follows the XDG music directory on every system, not only on Linux: `$XDG_MUSIC_DIR`, else the
/// `XDG_MUSIC_DIR` entry of `user-dirs.dirs`, else `Music` in the home folder. The library is a [soundsFolderName]
/// folder inside it, so the rest of the music collection never shows up as pads.
library;

import 'dart:io';

import 'package:logging/logging.dart';
import 'package:path/path.dart' as p;

final Logger _log = Logger('folders');

/// Name of the library folder inside the music directory.
const String soundsFolderName = 'Soundpad';

/// The user's home folder: `$HOME`, or `%USERPROFILE%` on Windows, where `HOME` is usually unset.
String? homeDirectory(Map<String, String> environment) =>
    _nonEmpty(environment['HOME']) ?? _nonEmpty(environment['USERPROFILE']);

/// The `user-dirs.dirs` file listing the XDG user directories: under `$XDG_CONFIG_HOME`, else `~/.config`.
String? userDirsFile(Map<String, String> environment) {
  final configHome = _nonEmpty(environment['XDG_CONFIG_HOME']);
  if (configHome != null && p.isAbsolute(configHome)) return p.join(configHome, 'user-dirs.dirs');
  final home = homeDirectory(environment);
  return home == null ? null : p.join(home, '.config', 'user-dirs.dirs');
}

/// Reads `XDG_MUSIC_DIR` from the [contents] of a `user-dirs.dirs` file.
///
/// Values are quoted and either absolute or start with `$HOME/`, which is replaced by [home]. A value that is
/// the home folder itself means the directory is disabled, and reads as `null`, like a missing entry.
String? parseMusicDir(String contents, String home) {
  final entry = RegExp(r'^\s*XDG_MUSIC_DIR\s*=\s*"([^"]*)"\s*$', multiLine: true).firstMatch(contents);
  final value = entry?.group(1);
  if (value == null) return null;
  final path = value == r'$HOME'
      ? home
      : value.startsWith(r'$HOME/')
      ? p.join(home, value.substring(r'$HOME/'.length))
      : value;
  if (!p.isAbsolute(path) || p.equals(path, home)) return null;
  return p.normalize(path);
}

/// The XDG music directory from [environment] and the [userDirs] file contents, if it was read.
///
/// `null` only when there is no home folder to fall back on.
String? musicDirectory(Map<String, String> environment, String? userDirs) {
  final fromEnvironment = _nonEmpty(environment['XDG_MUSIC_DIR']);
  if (fromEnvironment != null && p.isAbsolute(fromEnvironment)) return p.normalize(fromEnvironment);
  final home = homeDirectory(environment);
  if (home == null) return null;
  return (userDirs == null ? null : parseMusicDir(userDirs, home)) ?? p.join(home, 'Music');
}

/// The default sounds library: [soundsFolderName] inside the XDG music directory.
///
/// Without a home folder it falls back to `sounds` in the working directory. The folder may not exist yet; the
/// app creates it on start.
Future<Directory> defaultSoundsDir() async {
  final environment = Platform.environment;
  String? userDirs;
  final file = userDirsFile(environment);
  if (file != null) {
    try {
      userDirs = await File(file).readAsString();
    } on PathNotFoundException {
      // The usual case outside Linux: no XDG configuration, so the defaults apply.
    } on FileSystemException catch (err) {
      _log.warning('Failed to read $file; using the default music folder', err);
    }
  }
  final music = musicDirectory(environment, userDirs);
  if (music == null) {
    _log.warning('No home folder; the sounds library falls back to the working directory');
    return Directory(p.normalize(p.absolute('sounds')));
  }
  return Directory(p.join(music, soundsFolderName));
}

/// Opens [path] in the system file manager: Explorer, Finder, or whatever `xdg-open` picks on Linux.
///
/// Throws a [ProcessException] when the file manager cannot be started. Only the start is checked: Explorer
/// reports failure in its exit code even when it opens the folder.
Future<void> openFolder(String path) async {
  final executable = switch (Platform.operatingSystem) {
    'windows' => 'explorer',
    'macos' => 'open',
    _ => 'xdg-open',
  };
  await Process.start(executable, [path], mode: ProcessStartMode.detached);
  _log.info('Opened $path in the file manager');
}

String? _nonEmpty(String? value) => value == null || value.isEmpty ? null : value;
