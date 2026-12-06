/// Filesystem utilities that discover category directories and pair audio files with their covers.
///
/// A sound's cover is an image with the same stem in the category's [coversDirName] folder:
/// `memes/airhorn.mp3` pairs with `memes/covers/airhorn.png`. All reads are asynchronous so a scan never
/// blocks the UI isolate, and each directory is listed exactly once per pass: covers are paired through an
/// in-memory map keyed by lowercase stem.
library;

import 'dart:io';

import 'package:logging/logging.dart';
import 'package:path/path.dart' as p;

import 'model.dart';

final Logger _log = Logger('scanner');

/// File extensions recognized as audio sources.
const Set<String> supportedAudioExtensions = {'mp3', 'wav', 'ogg', 'flac'};

/// File extensions recognized as pad cover images.
const Set<String> supportedImageExtensions = {'png', 'jpg', 'jpeg', 'webp'};

/// Name of the folder inside each category that holds its covers.
const String coversDirName = 'covers';

/// The covers folder of the category holding the audio file at [audioPath].
String coversDirOf(String audioPath) => p.join(p.dirname(audioPath), coversDirName);

/// Lowercase extension of [path] without the dot, or an empty string if it has none.
String _lowercaseExtension(String path) {
  final ext = p.extension(path);
  return ext.isEmpty ? '' : ext.substring(1).toLowerCase();
}

/// Lists a category directory and its [coversDirName] folder, and returns the playable audio files, sorted by
/// name, with their covers.
///
/// Images are indexed by lowercase stem, so `SOUND.mp3` pairs with `covers/sound.PNG`. A category that cannot
/// be read yields an empty list and a logged warning; an unreadable covers folder only loses the covers.
Future<List<SoundItem>> scanSoundsInDir(Directory dir) async {
  final audioPaths = <String>[];
  Directory? coversDir;

  try {
    await for (final entity in dir.list(followLinks: false)) {
      if (entity is File && supportedAudioExtensions.contains(_lowercaseExtension(entity.path))) {
        audioPaths.add(entity.path);
      } else if (entity is Directory && p.basename(entity.path).toLowerCase() == coversDirName) {
        coversDir = entity;
      }
    }
  } on FileSystemException catch (err) {
    _log.warning('Failed to read category directory ${dir.path}', err);
    return const [];
  }

  final imagesByStem = <String, String>{};
  if (coversDir != null) {
    try {
      await for (final entity in coversDir.list(followLinks: false)) {
        if (entity is File && supportedImageExtensions.contains(_lowercaseExtension(entity.path))) {
          imagesByStem.putIfAbsent(p.basenameWithoutExtension(entity.path).toLowerCase(), () => entity.path);
        }
      }
    } on FileSystemException catch (err) {
      _log.warning('Failed to read covers directory ${coversDir.path}', err);
    }
  }

  final sounds = [
    for (final path in audioPaths)
      SoundItem(
        name: p.basenameWithoutExtension(path),
        path: path,
        imagePath: imagesByStem[p.basenameWithoutExtension(path).toLowerCase()],
      ),
  ]..sort((a, b) => a.name.compareTo(b.name));
  return sounds;
}

/// Scans [base] and returns one [CategoryTab] per subdirectory, sorted by name.
///
/// Returns `null` when [base] itself cannot be read, so the caller keeps its current library instead of
/// flashing an empty one.
Future<List<CategoryTab>?> scanLibrary(Directory base) async {
  final dirs = <Directory>[];
  try {
    await for (final entity in base.list(followLinks: false)) {
      if (entity is Directory) dirs.add(entity);
    }
  } on FileSystemException catch (err) {
    _log.warning('Failed to read sounds directory ${base.path}', err);
    return null;
  }

  dirs.sort((a, b) => p.basename(a.path).compareTo(p.basename(b.path)));
  return [for (final dir in dirs) CategoryTab(name: p.basename(dir.path), sounds: await scanSoundsInDir(dir))];
}
