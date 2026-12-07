import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:soundpad/data/services/library_scanner.dart';
import 'package:soundpad/domain/models/category_tab.dart';
import 'package:soundpad/domain/models/names.dart';
import 'package:soundpad/domain/models/sound_item.dart';

void main() {
  late Directory root;

  setUp(() async => root = await Directory.systemTemp.createTemp('soundpad_test_'));
  tearDown(() async => root.delete(recursive: true));

  Future<void> touch(String relative) async {
    final file = File(p.join(root.path, relative));
    await file.parent.create(recursive: true);
    await file.writeAsString('');
  }

  test('pairs covers from the covers folder case-insensitively and sorts sounds by name', () async {
    await touch('memes/b.mp3');
    await touch('memes/A.WAV');
    await touch('memes/covers/a.PNG');
    await touch('memes/covers/orphan.jpg');
    await touch('memes/covers/notes.txt');
    // Images next to the audio are no longer covers.
    await touch('memes/b.png');

    final sounds = await scanSoundsInDir(Directory(p.join(root.path, 'memes')));
    expect(sounds.map((s) => s.name), ['A', 'b']);
    expect(sounds[0].imagePath, p.join(root.path, 'memes', 'covers', 'a.PNG'));
    expect(sounds[1].imagePath, isNull);
  });

  test('audio files in the covers folder are not pads', () async {
    await touch('memes/covers/stray.mp3');
    expect(await scanSoundsInDir(Directory(p.join(root.path, 'memes'))), isEmpty);
  });

  test('lists the loose files first, then one sorted category per folder, and ignores nested files', () async {
    await touch('zeta/z.ogg');
    await touch('alpha/a.flac');
    await touch('alpha/nested/deep.mp3');
    await touch('loose.mp3');
    await touch('notes.txt');
    await touch('covers/loose.png');
    await Directory(p.join(root.path, 'empty')).create();

    final library = await scanLibrary(root);
    expect(library, isNotNull);
    expect(library!.map((c) => c.name), [rootCategoryName, 'alpha', 'empty', 'zeta']);
    expect(library[0].isRoot, isTrue);
    expect(library[0].sounds, [
      SoundItem(
        name: 'loose',
        path: p.join(root.path, 'loose.mp3'),
        imagePath: p.join(root.path, 'covers', 'loose.png'),
      ),
    ]);
    expect(library[1].sounds.map((s) => s.name), ['a']);
    expect(library[2].sounds, isEmpty);
    expect(library.skip(1).any((c) => c.isRoot), isFalse);
  });

  test('has no root category without loose files', () async {
    await touch('memes/horn.mp3');
    await touch('covers/orphan.png');
    expect((await scanLibrary(root))!.map((c) => c.name), ['memes']);
  });

  test('reports an unreadable library as null', () async {
    expect(await scanLibrary(Directory(p.join(root.path, 'missing'))), isNull);
  });

  test('rescanning an unchanged folder yields an equal library', () async {
    await touch('memes/horn.mp3');
    await touch('memes/covers/horn.png');
    final first = await scanLibrary(root);
    final second = await scanLibrary(root);
    expect(sameLibrary(first!, second!), isTrue);

    await touch('memes/new.mp3');
    expect(sameLibrary(first, (await scanLibrary(root))!), isFalse);
  });

  test('names sort as people read them and fold for search', () {
    final names = ['b', 'CAVALO', 'sound 10', 'a-cabeça', 'Água', 'sound 2', 'abacaxi', 'sound 02'];
    expect(names..sort(compareNames), [
      'a-cabeça',
      'abacaxi',
      'Água',
      'b',
      'CAVALO',
      'sound 02',
      'sound 2',
      'sound 10',
    ]);
    expect(compareNames('a', 'A'), isNot(0));
    expect(compareNames('take 007', 'take 7'), lessThan(0));
    expect(compareNames('take 0', 'take 00'), lessThan(0));
    expect(compareNames('take 009', 'take 10'), lessThan(0));
    expect(compareNames('take 12', 'take 9'), greaterThan(0));
    expect(foldName('Ação É ÜBER'), 'acao e uber');
  });

  test('sorts categories and sounds in reading order', () async {
    await touch('Zeta/b.mp3');
    await touch('alpha/sound 10.mp3');
    await touch('alpha/Sound 9.mp3');
    await touch('Árvore/x.mp3');
    final library = (await scanLibrary(root))!;
    expect(library.map((c) => c.name), ['alpha', 'Árvore', 'Zeta']);
    expect(library.first.sounds.map((s) => s.name), ['Sound 9', 'sound 10']);
  });

  test('models compare by value', () {
    const a = SoundItem(name: 'x', path: '/x.mp3');
    const b = SoundItem(name: 'x', path: '/x.mp3');
    expect(a, b);
    expect(const CategoryTab(name: 'c', sounds: [a]), const CategoryTab(name: 'c', sounds: [b]));
  });
}
