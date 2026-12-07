import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:soundpad/data/repositories/library/rename.dart';
import 'package:soundpad/domain/models/names.dart';

void main() {
  test('accepts ordinary names and refuses what Windows cannot store', () {
    for (final name in ['airhorn', 'Sad Trombone (remix)', 'é ação', '.hidden', 'con-cert']) {
      expect(isValidSoundName(name), isTrue, reason: name);
    }
    for (final name in [
      '',
      '   ',
      'a/b',
      r'a\b',
      'what?',
      'a:b',
      'a*',
      '"q"',
      '<x>',
      'a|b',
      'tab\there',
      'end.',
      'end ',
    ]) {
      expect(isValidSoundName(name), isFalse, reason: name);
    }
    expect(isValidSoundName('CON'), isFalse);
    expect(isValidSoundName('lpt1'), isFalse);
    expect(isValidSoundName('x' * 201), isFalse);
  });

  group('renameSound', () {
    late Directory category;

    setUp(() async {
      final root = await Directory.systemTemp.createTemp('soundpad_rename_test_');
      category = Directory(p.join(root.path, 'memes'));
      await Directory(p.join(category.path, 'covers')).create(recursive: true);
    });
    tearDown(() => category.parent.delete(recursive: true));

    Future<String> touch(String relative) async {
      final file = File(p.join(category.path, relative));
      await file.writeAsString(relative);
      return file.path;
    }

    Future<List<String>> names([String sub = '']) async =>
        (await Directory(p.join(category.path, sub))
              .list()
              .where((e) => e is File)
              .map((e) => p.basename(e.path))
              .toList())
          ..sort();

    test('keeps the extension and moves the covers along', () async {
      final audio = await touch('horn.mp3');
      await touch('covers/HORN.png');
      await touch('covers/other.png');

      expect(await renameSound(audio, 'air horn'), p.join(category.path, 'air horn.mp3'));
      expect(await names(), ['air horn.mp3']);
      expect(await names('covers'), ['air horn.png', 'other.png']);
    });

    test('replaces an orphan cover that already had the new name', () async {
      final audio = await touch('horn.mp3');
      await touch('covers/horn.png');
      await touch('covers/new.jpg');

      await renameSound(audio, 'new');
      expect(await names('covers'), ['new.png']);
      expect(await File(p.join(category.path, 'covers', 'new.png')).readAsString(), 'covers/horn.png');
    });

    test('reports the new path when the sound moved but a cover could not', () async {
      final audio = await touch('horn.mp3');
      await touch('covers/horn.png');
      // A folder in the way: the cover cannot take its name, on any system.
      await Directory(p.join(category.path, 'covers', 'new.png')).create();

      final renamed = p.join(category.path, 'new.mp3');
      await expectLater(
        renameSound(audio, 'new'),
        throwsA(
          isA<RenameException>()
              .having((e) => e.problem, 'problem', RenameProblem.file)
              .having((e) => e.renamedTo, 'renamedTo', renamed),
        ),
      );
      expect(await names(), ['new.mp3']);
    });

    test('refuses a name another file has, and allows a change of case', () async {
      final audio = await touch('horn.mp3');
      await touch('taken.mp3');

      await expectLater(
        renameSound(audio, 'taken'),
        throwsA(isA<RenameException>().having((e) => e.problem, 'problem', RenameProblem.exists)),
      );
      expect(await names(), ['horn.mp3', 'taken.mp3']);

      await renameSound(audio, 'Horn');
      expect(await names(), ['Horn.mp3', 'taken.mp3']);
    });
  });
}
