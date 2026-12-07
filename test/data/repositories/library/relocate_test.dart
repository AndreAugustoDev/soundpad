import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:soundpad/data/repositories/library/relocate.dart';

void main() {
  late Directory root;
  late Directory library;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('soundpad_relocate_test_');
    library = Directory(p.join(root.path, 'Soundpad'));
    for (final file in [
      'bell.mp3',
      'covers/bell.png',
      'memes/horn.mp3',
      'memes/covers/horn.png',
      'shortcuts.yml',
      'desktop.ini',
    ]) {
      final target = File(p.joinAll([library.path, ...file.split('/')]));
      await target.parent.create(recursive: true);
      await target.writeAsString(file);
    }
  });
  tearDown(() => root.delete(recursive: true));

  Future<List<String>> tree(Directory folder) async => [
    await for (final entry in folder.list(recursive: true))
      if (entry is File) p.relative(entry.path, from: folder.path).replaceAll(r'\', '/'),
  ]..sort();

  test('overlaps tells nested and equal folders apart from siblings', () {
    final a = p.join(root.path, 'a');
    expect(overlaps(a, a), isTrue);
    expect(overlaps(a, p.join(a, 'b')), isTrue);
    expect(overlaps(p.join(a, 'b'), a), isTrue);
    expect(overlaps(a, p.join(root.path, 'ab')), isFalse);
  });

  test('moves everything but the system files into a new folder', () async {
    final target = Directory(p.join(root.path, 'elsewhere', 'Sounds'));
    // bell.mp3, covers, memes and shortcuts.yml: folders move whole.
    expect(await moveLibrary(library, target), 4);
    expect(await tree(target), [
      'bell.mp3',
      'covers/bell.png',
      'memes/covers/horn.png',
      'memes/horn.mp3',
      'shortcuts.yml',
    ]);
    expect(await File(p.join(target.path, 'memes', 'horn.mp3')).readAsString(), 'memes/horn.mp3');
    expect(await tree(library), ['desktop.ini']);
  });

  test('joins a folder that already holds other things', () async {
    final target = Directory(p.join(root.path, 'Music'));
    await File(p.join(target.path, 'other', 'song.flac')).create(recursive: true);
    await File(p.join(target.path, 'Desktop.ini')).writeAsString('kept');
    await moveLibrary(library, target);
    expect(await tree(target), contains('other/song.flac'));
    expect(await tree(target), contains('memes/horn.mp3'));
    expect(await File(p.join(target.path, 'Desktop.ini')).readAsString(), 'kept');
  });

  test('refuses a name the new folder has, without moving anything', () async {
    final target = Directory(p.join(root.path, 'Music'));
    await Directory(p.join(target.path, 'MEMES')).create(recursive: true);
    await expectLater(
      moveLibrary(library, target),
      throwsA(
        isA<RelocateException>()
            .having((e) => e.problem, 'problem', RelocateProblem.exists)
            .having((e) => e.name, 'name', 'memes'),
      ),
    );
    expect(await tree(library), hasLength(6));
  });

  test('refuses the library itself, a folder inside it and one holding it', () async {
    for (final target in [library, Directory(p.join(library.path, 'memes', 'new')), root]) {
      await expectLater(
        moveLibrary(library, target),
        throwsA(isA<RelocateException>().having((e) => e.problem, 'problem', RelocateProblem.nested)),
        reason: target.path,
      );
    }
    expect(await tree(library), hasLength(6));
  });

  test('a library that does not exist moves nothing', () async {
    final target = Directory(p.join(root.path, 'new'));
    expect(await moveLibrary(Directory(p.join(root.path, 'missing')), target), 0);
    expect(await target.exists(), isTrue);
  });
}
