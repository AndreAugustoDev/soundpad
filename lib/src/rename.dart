/// Renaming a sound: checking the new name and moving the audio file together with its covers.
///
/// Names are checked against the strictest of the three systems (Windows), so a library renamed on one
/// computer still opens on another.
library;

import 'dart:io';

import 'package:logging/logging.dart';
import 'package:path/path.dart' as p;

import 'scanner.dart';

final Logger _log = Logger('rename');

/// Characters no file name may hold on Windows, besides control characters.
const String forbiddenNameCharacters = r'\/:*?"<>|';

/// Device names Windows reserves, with or without an extension.
final RegExp _reservedName = RegExp(r'^(con|prn|aux|nul|com[1-9]|lpt[1-9])$', caseSensitive: false);

/// Whether [name] can be a sound's new name (its file name without the extension).
///
/// It must not be blank, hold [forbiddenNameCharacters] or control characters, end with a dot or a space, be a
/// reserved device name such as `CON`, or be longer than 200 characters.
bool isValidSoundName(String name) {
  if (name.trim().isEmpty || name.length > 200) return false;
  if (name.endsWith('.') || name.endsWith(' ')) return false;
  if (_reservedName.hasMatch(name)) return false;
  for (final unit in name.codeUnits) {
    if (unit < 0x20 || forbiddenNameCharacters.codeUnits.contains(unit)) return false;
  }
  return true;
}

/// Why a sound could not be renamed.
enum RenameProblem {
  /// Another file in the category already has the name.
  exists,

  /// The operating system refused to move the audio file or one of its covers.
  file,
}

/// A sound that could not be renamed, with the [problem] and the operating system's [detail].
final class RenameException implements Exception {
  /// Creates the exception for [problem], described by [detail]; [renamedTo] is the audio file's new path when it
  /// moved and only its covers did not.
  const RenameException(this.problem, [this.detail = '', this.renamedTo]);

  /// What went wrong.
  final RenameProblem problem;

  /// The cause, from the operating system; empty when [problem] says it all.
  final String detail;

  /// The audio file's new path when it was renamed but one of its covers was not; `null` when the audio file
  /// kept its name. Whatever refers to the sound by path must follow it then.
  final String? renamedTo;

  @override
  String toString() => 'RenameException(${problem.name}: $detail${renamedTo == null ? '' : ', renamed to $renamedTo'})';
}

/// Renames the sound at [audioPath] to [newName], keeping its extension, and its covers with it; returns the
/// new audio path. A change of case only is allowed.
///
/// [newName] must pass [isValidSoundName]. Throws a [RenameException], with [RenameException.renamedTo] set when
/// the audio file moved but a cover did not. A cover that already had the new name belonged to no sound, since no
/// audio file had it, and is replaced.
Future<String> renameSound(String audioPath, String newName) async {
  assert(isValidSoundName(newName), 'invalid sound name: $newName');
  final oldName = p.basenameWithoutExtension(audioPath);
  final target = p.join(p.dirname(audioPath), '$newName${p.extension(audioPath)}');
  if (target == audioPath) return audioPath;
  // On a case-insensitive disk the old file answers to the new name too; that is not a clash.
  final caseOnly = newName.toLowerCase() == oldName.toLowerCase();
  try {
    if (!caseOnly && await FileSystemEntity.type(target, followLinks: false) != FileSystemEntityType.notFound) {
      throw const RenameException(RenameProblem.exists);
    }
    await File(audioPath).rename(target);
  } on FileSystemException catch (err) {
    _log.warning('Failed to rename $audioPath to $target', err);
    throw RenameException(RenameProblem.file, err.osError?.message ?? err.message);
  }
  _log.info('Renamed $audioPath to $target');
  try {
    await _renameCovers(Directory(coversDirOf(audioPath)), oldName, newName);
  } on FileSystemException catch (err) {
    _log.warning('Renamed the sound but not all of its covers in ${coversDirOf(audioPath)}', err);
    throw RenameException(RenameProblem.file, err.osError?.message ?? err.message, target);
  }
  return target;
}

/// Gives every cover of [oldName] in [dir] the stem [newName], replacing covers that already had it.
///
/// Throws a [FileSystemException].
Future<void> _renameCovers(Directory dir, String oldName, String newName) async {
  final covers = <File>[];
  final clashing = <File>[];
  if (!await dir.exists()) return;
  await for (final entity in dir.list(followLinks: false)) {
    final ext = p.extension(entity.path).toLowerCase();
    if (entity is! File || !supportedImageExtensions.contains(ext.isEmpty ? '' : ext.substring(1))) continue;
    final stem = p.basenameWithoutExtension(entity.path).toLowerCase();
    if (stem == oldName.toLowerCase()) {
      covers.add(entity);
    } else if (stem == newName.toLowerCase()) {
      clashing.add(entity);
    }
  }
  if (covers.isEmpty) return;
  for (final orphan in clashing) {
    await orphan.delete();
    _log.info('Removed cover ${orphan.path}, replaced by the renamed sound\'s');
  }
  for (final cover in covers) {
    await cover.rename(p.join(dir.path, '$newName${p.extension(cover.path)}'));
  }
}
