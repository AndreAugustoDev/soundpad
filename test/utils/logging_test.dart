import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:logging/logging.dart';
import 'package:path/path.dart' as p;
import 'package:soundpad/utils/logging.dart';

void main() {
  final root = p.rootPrefix(p.current);

  test('puts the log where each system keeps them', () {
    final local = p.join(root, 'Users', 'ana', 'AppData', 'Local');
    expect(logDirectory({'LOCALAPPDATA': local}, 'windows'), p.join(local, 'Soundpad', 'logs'));
    final home = p.join(root, 'home', 'ana');
    expect(logDirectory({'HOME': home}, 'macos'), p.join(home, 'Library', 'Logs', 'Soundpad'));
    expect(logDirectory({'HOME': home}, 'linux'), p.join(home, '.local', 'state', 'soundpad'));
    final state = p.join(root, 'state');
    expect(logDirectory({'HOME': home, 'XDG_STATE_HOME': state}, 'linux'), p.join(state, 'soundpad'));
    expect(logDirectory({'HOME': home, 'XDG_STATE_HOME': 'relative'}, 'linux'), contains('.local'));
    expect(logDirectory({}, 'windows'), isNull);
    expect(logDirectory({'HOME': ''}, 'linux'), isNull);
  });

  test('writes a record with its error and stack trace on indented lines', () {
    final record = LogRecord(
      Level.SEVERE,
      'Failed',
      'scanner',
      StateError('bad'),
      StackTrace.fromString('#0 a\n#1 b\n'),
    );
    final text = formatLogRecord(record);
    expect(text, startsWith('${record.time.toIso8601String()} SEVERE [scanner] Failed\n  error: Bad state: bad'));
    expect(text, endsWith('\n  #0 a\n  #1 b'));
  });

  test('appends to the file and sets a large one aside', () async {
    final dir = await Directory.systemTemp.createTemp('soundpad_logs_test_');
    addTearDown(() => dir.delete(recursive: true));
    await File(p.join(dir.path, logFileName)).writeAsString('x' * (maxLogBytes + 1));

    final file = await LogFile.open(dir.path);
    expect(file, isNotNull);
    file?.write(LogRecord(Level.INFO, 'Hello', 'app'));
    await file?.close();

    expect(await File(p.join(dir.path, previousLogFileName)).length(), maxLogBytes + 1);
    expect(await File(p.join(dir.path, logFileName)).readAsString(), contains('INFO [app] Hello'));
  });
}
