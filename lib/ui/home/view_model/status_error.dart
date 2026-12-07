/// The errors shown in the status bar, stored unformatted so they follow language changes.
library;

import 'package:path/path.dart' as p;

import '../../../data/repositories/library/covers.dart';
import '../../../data/repositories/library/rename.dart';
import '../../core/localization/i18n.dart';

/// A user-facing error, stored unformatted so it follows language changes.
sealed class StatusError {
  const StatusError(this.path, this.error);

  /// Path the failed operation was about.
  final String path;

  /// Description of the cause, from the operating system.
  final String error;

  /// The message in the active language.
  String message(Translations t);
}

/// The sounds folder could not be created.
final class CreateFolderError extends StatusError {
  /// Creates the error for [path] failing with [error].
  const CreateFolderError(super.path, super.error);

  @override
  String message(Translations t) => t.errors.createFolderFailed(path: path, error: error);
}

/// A sound file could not be deleted.
final class DeleteError extends StatusError {
  /// Creates the error for [path] failing with [error].
  const DeleteError(super.path, super.error);

  @override
  String message(Translations t) => t.errors.deleteFailed(path: path, error: error);
}

/// A sound's cover could not be set.
final class CoverError extends StatusError {
  /// Creates the error for the sound at [path] failing with [problem], described by [error].
  const CoverError(super.path, this.problem, super.error);

  /// What went wrong.
  final CoverProblem problem;

  @override
  String message(Translations t) {
    final name = p.basenameWithoutExtension(path);
    return switch (problem) {
      CoverProblem.notImage => t.errors.coverNotImage(name: name),
      CoverProblem.tooLarge => t.errors.coverTooLarge(name: name, maxMb: maxCoverBytes ~/ (1024 * 1024)),
      CoverProblem.download => t.errors.coverDownloadFailed(name: name, error: error),
      CoverProblem.file => t.errors.coverSaveFailed(name: name, error: error),
    };
  }
}

/// A sound could not be renamed.
final class RenameError extends StatusError {
  /// Creates the error for the sound at [path] failing with [problem]; [error] is the operating system's
  /// description, or the wanted name when it is taken.
  const RenameError(super.path, this.problem, super.error);

  /// What went wrong.
  final RenameProblem problem;

  @override
  String message(Translations t) => switch (problem) {
    RenameProblem.exists => t.errors.renameExists(name: error),
    RenameProblem.file => t.errors.renameFailed(name: p.basenameWithoutExtension(path), error: error),
  };
}

/// Why a keyboard shortcut does not work.
enum ShortcutProblem {
  /// The system refused it, as when another app owns it.
  unavailable,

  /// The shortcuts file could not be written.
  save,
}

/// A keyboard shortcut could not be registered or saved.
final class ShortcutError extends StatusError {
  /// Creates the error for [problem]: [path] is the sound for [ShortcutProblem.unavailable], with its [keys], and
  /// the shortcuts file for [ShortcutProblem.save]; [error] is the system's description.
  const ShortcutError(super.path, this.problem, super.error, {this.keys = ''});

  /// What went wrong.
  final ShortcutProblem problem;

  /// The refused combination, as shown to the user.
  final String keys;

  @override
  String message(Translations t) => switch (problem) {
    ShortcutProblem.unavailable => t.errors.shortcutUnavailable(
      keys: keys,
      name: p.basenameWithoutExtension(path),
      error: error,
    ),
    ShortcutProblem.save => t.errors.shortcutSaveFailed(path: path, error: error),
  };
}
