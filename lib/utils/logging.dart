/// The log file: every log record is also appended to [logFileName] in the platform's log folder, so release
/// builds, where `dart:developer` logs go nowhere without a debugger, still leave a trace to report.
///
/// The folder is `%LOCALAPPDATA%\Soundpad\logs` on Windows, `~/Library/Logs/Soundpad` on macOS (inside the app's
/// container when sandboxed) and `$XDG_STATE_HOME/soundpad` (default `~/.local/state/soundpad`) elsewhere. A file
/// that grew past [maxLogBytes] is kept as [previousLogFileName] when the app starts, replacing the one before.
library;

import 'dart:async';
import 'dart:io';

import 'package:logging/logging.dart';
import 'package:path/path.dart' as p;

/// Name of the current log file.
const String logFileName = 'soundpad.log';

/// Name the previous log file is kept under once the current one grows past [maxLogBytes].
const String previousLogFileName = 'soundpad.1.log';

/// Size past which the log file is set aside at the next start.
const int maxLogBytes = 1024 * 1024;

/// The folder the log file goes in on [operatingSystem] (as [Platform.operatingSystem] names it), from
/// [environment]; `null` when the variables it needs are unset.
String? logDirectory(Map<String, String> environment, String operatingSystem) {
  String? nonEmpty(String name) => (environment[name]?.isEmpty ?? true) ? null : environment[name];
  switch (operatingSystem) {
    case 'windows':
      final localAppData = nonEmpty('LOCALAPPDATA');
      return localAppData == null ? null : p.join(localAppData, 'Soundpad', 'logs');
    case 'macos':
      final home = nonEmpty('HOME');
      return home == null ? null : p.join(home, 'Library', 'Logs', 'Soundpad');
    default:
      final state = nonEmpty('XDG_STATE_HOME');
      if (state != null && p.isAbsolute(state)) return p.join(state, 'soundpad');
      final home = nonEmpty('HOME');
      return home == null ? null : p.join(home, '.local', 'state', 'soundpad');
  }
}

/// One log record as a line of the log file, followed by its error and stack trace when it has them.
String formatLogRecord(LogRecord record) {
  final buffer = StringBuffer()
    ..write(record.time.toIso8601String())
    ..write(' ')
    ..write(record.level.name)
    ..write(' [')
    ..write(record.loggerName)
    ..write('] ')
    ..write(record.message);
  if (record.error case final error?) buffer.write('\n  error: $error');
  if (record.stackTrace case final stack?) {
    buffer.write('\n  ${stack.toString().trimRight().replaceAll('\n', '\n  ')}');
  }
  return buffer.toString();
}

/// Appends log records to a file through an [IOSink], so writing never blocks the UI isolate.
final class LogFile {
  LogFile._(this.path, this._sink) {
    // A write that fails (disk full, file removed) stops the file; the records still reach dart:developer.
    unawaited(
      _sink.done.then<void>(
        (_) {},
        onError: (Object err) {
          _closed = true;
          stderr.writeln('Soundpad: the log file $path stopped working: $err');
        },
      ),
    );
  }

  /// Path of the file being written.
  final String path;

  final IOSink _sink;
  bool _closed = false;

  /// Opens [logFileName] in [directory], creating the folder and setting aside a file that grew past
  /// [maxLogBytes]; `null` when it cannot be opened, which is reported on the standard error.
  static Future<LogFile?> open(String directory) async {
    final file = File(p.join(directory, logFileName));
    try {
      await Directory(directory).create(recursive: true);
      if (await file.exists() && await file.length() > maxLogBytes) {
        await file.rename(p.join(directory, previousLogFileName));
      }
      return LogFile._(file.path, file.openWrite(mode: FileMode.append));
    } on FileSystemException catch (err) {
      stderr.writeln('Soundpad: cannot open the log file ${file.path}: $err');
      return null;
    }
  }

  /// Appends [record].
  void write(LogRecord record) {
    if (_closed) return;
    _sink.writeln(formatLogRecord(record));
  }

  /// Writes what is buffered and closes the file.
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    try {
      await _sink.close();
    } on FileSystemException catch (err) {
      stderr.writeln('Soundpad: failed to close the log file $path: $err');
    }
  }
}
