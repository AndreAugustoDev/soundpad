/// Moving the sounds library to another folder: its categories, loose sounds, covers and shortcuts file.
///
/// Each top-level entry is renamed into the new folder, or copied then deleted when the two folders are on
/// different drives. Nothing is overwritten: a name the new folder already has stops the move before it starts,
/// and a failure part way puts back what was already moved.
library;

import 'dart:io';

import 'package:logging/logging.dart';
import 'package:path/path.dart' as p;

import '../../../utils/io.dart';

final Logger _log = Logger('relocate');

/// Files the operating system keeps in folders on its own, in lowercase: left where they are, and never a
/// reason to refuse a move.
const Set<String> systemFileNames = {'.ds_store', 'desktop.ini', 'thumbs.db'};

/// Why the library could not be moved.
enum RelocateProblem {
  /// The new folder is the library, is inside it or holds it.
  nested,

  /// The new folder already has an entry with the name of one of the library's.
  exists,

  /// The disk refused: the new folder could not be created, or an entry could not be moved.
  failed,
}

/// The library could not be moved, because of [problem]; nothing was left moved.
final class RelocateException implements Exception {
  /// Creates the exception for [problem], with the entry it concerns ([name]) and the system's [detail].
  const RelocateException(this.problem, {this.name, this.detail});

  /// What went wrong.
  final RelocateProblem problem;

  /// The library entry that could not be moved or whose name is taken, if any.
  final String? name;

  /// The system's description of the failure, if any.
  final String? detail;

  @override
  String toString() => 'RelocateException($problem, name: $name, detail: $detail)';
}

/// Whether the folders [a] and [b] are the same or one holds the other.
bool overlaps(String a, String b) => p.equals(a, b) || p.isWithin(a, b) || p.isWithin(b, a);

/// The entries of [folder] a move takes along: all of them but the [systemFileNames]. Empty when it does not
/// exist.
///
/// Throws a [FileSystemException] when the folder cannot be read.
Future<List<FileSystemEntity>> libraryEntries(Directory folder) async {
  final entries = <FileSystemEntity>[];
  try {
    await for (final entry in folder.list(followLinks: false)) {
      if (!systemFileNames.contains(p.basename(entry.path).toLowerCase())) entries.add(entry);
    }
  } on PathNotFoundException {
    return const [];
  }
  return entries;
}

/// Moves everything in the library [from] into the folder [to], created if missing, and returns how many entries
/// moved. The emptied [from] stays.
///
/// Throws a [RelocateException] when [to] overlaps [from], when [to] already has a name of [from]'s (compared
/// without regard to case, as on Windows and macOS), or when the disk refuses; entries moved before a failure are
/// put back.
Future<int> moveLibrary(Directory from, Directory to) async {
  if (overlaps(from.path, to.path)) throw const RelocateException(RelocateProblem.nested);
  final List<FileSystemEntity> entries;
  final Set<String> taken;
  try {
    entries = await libraryEntries(from);
    await to.create(recursive: true);
    taken = {for (final entry in await libraryEntries(to)) p.basename(entry.path).toLowerCase()};
  } on FileSystemException catch (err) {
    _log.severe('Failed to prepare moving ${from.path} to ${to.path}', err);
    throw RelocateException(RelocateProblem.failed, detail: err.detail);
  }
  for (final entry in entries) {
    final name = p.basename(entry.path);
    if (taken.contains(name.toLowerCase())) throw RelocateException(RelocateProblem.exists, name: name);
  }

  final moved = <({FileSystemEntity entry, String from})>[];
  for (final entry in entries) {
    final name = p.basename(entry.path);
    final target = p.join(to.path, name);
    try {
      moved.add((entry: await _move(entry, target), from: entry.path));
    } on FileSystemException catch (err) {
      _log.severe('Failed to move ${entry.path} to $target', err);
      await _putBack(moved);
      throw RelocateException(RelocateProblem.failed, name: name, detail: err.detail);
    }
  }
  _log.info('Moved ${moved.length} entries from ${from.path} to ${to.path}');
  return moved.length;
}

/// Moves [entry] to [target] and returns it there. Across drives, where a rename cannot, it copies then deletes;
/// a copy that fails is removed, and a source that cannot be deleted afterwards is only logged, since the copy is
/// complete.
Future<FileSystemEntity> _move(FileSystemEntity entry, String target) async {
  try {
    return await entry.rename(target);
  } on FileSystemException catch (err) {
    if (!_isCrossDevice(err)) rethrow;
  }
  try {
    await _copy(entry, target);
  } on FileSystemException {
    try {
      await _at(entry, target).delete(recursive: true);
    } on FileSystemException catch (err) {
      _log.warning('Failed to remove the partial copy $target', err);
    }
    rethrow;
  }
  try {
    await entry.delete(recursive: true);
  } on FileSystemException catch (err) {
    _log.warning('Copied ${entry.path} to $target but could not delete the original', err);
  }
  return _at(entry, target);
}

/// Moves the [moved] entries back where they came from, the last first, after a failed move.
Future<void> _putBack(List<({FileSystemEntity entry, String from})> moved) async {
  for (final (:entry, :from) in moved.reversed) {
    try {
      await _move(entry, from);
    } on FileSystemException catch (err) {
      _log.severe('Failed to move ${entry.path} back to $from', err);
    }
  }
}

/// Copies [entry] to [target], which must not exist, with a folder's whole contents.
Future<void> _copy(FileSystemEntity entry, String target) async {
  switch (entry) {
    case File():
      await entry.copy(target);
    case Link():
      await Link(target).create(await entry.target());
    case Directory():
      await Directory(target).create();
      await for (final child in entry.list(followLinks: false)) {
        await _copy(child, p.join(target, p.basename(child.path)));
      }
  }
}

/// An entry of [entry]'s kind at [path].
FileSystemEntity _at(FileSystemEntity entry, String path) => switch (entry) {
  Link() => Link(path),
  Directory() => Directory(path),
  _ => File(path),
};

/// Whether a rename failed because the target is on another drive: `ERROR_NOT_SAME_DEVICE` on Windows, `EXDEV`
/// elsewhere.
bool _isCrossDevice(FileSystemException err) => err.osError?.errorCode == (Platform.isWindows ? 17 : 18);
