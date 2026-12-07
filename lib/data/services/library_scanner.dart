/// Filesystem utilities that discover category directories and pair audio files with their covers.
///
/// Each subdirectory of the library is a category, and audio files placed directly in the library form the root
/// category. A sound's cover is an image with the same stem in the [coversDirName] folder next to it:
/// `memes/airhorn.mp3` pairs with `memes/covers/airhorn.png`, and `airhorn.mp3` with `covers/airhorn.png`.
/// All reads are asynchronous so a scan never blocks the UI isolate, and each directory is listed exactly once per
/// pass: covers are paired through an in-memory map keyed by lowercase stem.
library;

import 'dart:io';

import 'package:logging/logging.dart';
import 'package:path/path.dart' as p;

import '../../domain/models/category_tab.dart';
import '../../domain/models/names.dart';
import '../../domain/models/sound_item.dart';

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

/// Lists a category directory and its [coversDirName] folder, and returns the playable audio files, in
/// [compareNames] order, with their covers.
///
/// Images are indexed by lowercase stem, so `SOUND.mp3` pairs with `covers/sound.PNG`. A category that cannot
/// be read yields an empty list and a logged warning; an unreadable covers folder only loses the covers.
Future<List<SoundItem>> scanSoundsInDir(Directory dir) async {
  final audioPaths = <String>[];
  Directory? coversDir;

  try {
    await for (final entity in dir.list(followLinks: false)) {
      if (entity is File && _isAudio(entity)) {
        audioPaths.add(entity.path);
      } else if (entity is Directory && _isCoversDir(entity)) {
        coversDir = entity;
      }
    }
  } on FileSystemException catch (err) {
    _log.warning('Failed to read category directory ${dir.path}', err);
    return const [];
  }
  return _pairCovers(audioPaths, coversDir);
}

bool _isAudio(File file) => supportedAudioExtensions.contains(_lowercaseExtension(file.path));

bool _isCoversDir(Directory dir) => p.basename(dir.path).toLowerCase() == coversDirName;

/// The sounds at [audioPaths], sorted by name, with the images of [coversDir] paired by stem.
Future<List<SoundItem>> _pairCovers(List<String> audioPaths, Directory? coversDir) async {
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

  return [
    for (final path in audioPaths)
      SoundItem(
        name: p.basenameWithoutExtension(path),
        path: path,
        imagePath: imagesByStem[p.basenameWithoutExtension(path).toLowerCase()],
      ),
  ]..sort((a, b) => compareNames(a.name, b.name));
}

/// Scans [base] and returns its categories: first the audio files placed directly in [base], as the root category
/// ([CategoryTab.isRoot], only when there are any), then one [CategoryTab] per subdirectory, in [compareNames]
/// order.
///
/// [base]'s own [coversDirName] folder holds the covers of the root sounds, so it is not a category.
///
/// Returns `null` when [base] itself cannot be read, so the caller keeps its current library instead of
/// flashing an empty one.
Future<List<CategoryTab>?> scanLibrary(Directory base) async {
  final dirs = <Directory>[];
  final rootAudio = <String>[];
  Directory? rootCovers;
  try {
    await for (final entity in base.list(followLinks: false)) {
      if (entity is Directory) {
        if (_isCoversDir(entity)) {
          rootCovers = entity;
        } else {
          dirs.add(entity);
        }
      } else if (entity is File && _isAudio(entity)) {
        rootAudio.add(entity.path);
      }
    }
  } on FileSystemException catch (err) {
    _log.warning('Failed to read sounds directory ${base.path}', err);
    return null;
  }

  dirs.sort((a, b) => compareNames(p.basename(a.path), p.basename(b.path)));
  // The folders are listed at the same time: each pass waits for the slowest one rather than for all of them in
  // turn.
  final scanned = await Future.wait([
    if (rootAudio.isNotEmpty) _pairCovers(rootAudio, rootCovers),
    for (final dir in dirs) scanSoundsInDir(dir),
  ]);
  final categorySounds = rootAudio.isEmpty ? scanned : scanned.skip(1);
  return [
    if (rootAudio.isNotEmpty) CategoryTab(name: rootCategoryName, sounds: scanned.first),
    for (final (index, sounds) in categorySounds.indexed)
      CategoryTab(name: p.basename(dirs[index].path), sounds: sounds),
  ];
}
