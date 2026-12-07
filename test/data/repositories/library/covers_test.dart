import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:soundpad/data/repositories/library/covers.dart';

/// The first bytes of a PNG, enough for [sniffImageExtension].
const List<int> png = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0, 0, 0, 0];

/// The first bytes of a JPEG.
const List<int> jpeg = [0xFF, 0xD8, 0xFF, 0xE0, 0, 0];

/// The first bytes of a WebP: `RIFF`, a size, `WEBP`.
const List<int> webp = [0x52, 0x49, 0x46, 0x46, 0, 0, 0, 0, 0x57, 0x45, 0x42, 0x50];

void main() {
  test('sniffs PNG, JPEG and WebP from their first bytes', () {
    expect(sniffImageExtension(png), 'png');
    expect(sniffImageExtension(jpeg), 'jpg');
    expect(sniffImageExtension(webp), 'webp');
    expect(sniffImageExtension('<!doctype html>'.codeUnits), isNull);
    expect(sniffImageExtension(const []), isNull);
  });

  test('accepts only http and https addresses with a host', () {
    expect(parseCoverUrl(' https://example.com/a.png '), Uri.parse('https://example.com/a.png'));
    expect(parseCoverUrl('http://example.com'), isNotNull);
    expect(parseCoverUrl('ftp://example.com/a.png'), isNull);
    expect(parseCoverUrl('file:///C:/a.png'), isNull);
    expect(parseCoverUrl('example.com/a.png'), isNull);
    expect(parseCoverUrl(''), isNull);
  });

  test('reads the dialog field as a URL, a file URI or an absolute path', () {
    final image = p.join(p.rootPrefix(p.current), 'pics', 'horn.png');
    expect(parseCoverSource('https://example.com/a.png'), isA<UrlCoverSource>());
    expect((parseCoverSource(image) as FileCoverSource).path, image);
    // Windows' "Copy as path" wraps the path in quotes.
    expect((parseCoverSource(' "$image" ') as FileCoverSource).path, image);
    expect((parseCoverSource(Uri.file(image).toString()) as FileCoverSource).path, image);
    expect(parseCoverSource('pics/horn.png'), isNull);
    expect(parseCoverSource('ftp://example.com/a.png'), isNull);
    expect(parseCoverSource('  '), isNull);
  });

  group('with a category on disk', () {
    late Directory root;
    late String audio;

    setUp(() async {
      root = await Directory.systemTemp.createTemp('soundpad_covers_test_');
      audio = p.join(root.path, 'memes', 'Horn.mp3');
      await File(audio).create(recursive: true);
    });
    tearDown(() => root.delete(recursive: true));

    Future<String> image(String name, List<int> bytes) async {
      final file = File(p.join(root.path, name));
      await file.writeAsBytes(bytes);
      return file.path;
    }

    test('saves a file as covers/<stem>.<real format> and removes the covers it replaces', () async {
      final covers = Directory(p.join(root.path, 'memes', 'covers'));
      await covers.create();
      await File(p.join(covers.path, 'horn.png')).writeAsBytes(png);
      await File(p.join(covers.path, 'other.png')).writeAsBytes(png);

      // Named .png but really a JPEG: the bytes decide.
      final saved = await setCoverFromFile(audio, await image('photo.png', jpeg));
      expect(saved, p.join(covers.path, 'Horn.jpg'));
      final names = (await covers.list().toList()).map((e) => p.basename(e.path)).toList()..sort();
      expect(names, ['Horn.jpg', 'other.png']);
    });

    test('replaces a cover whose name differs from the new one only in case', () async {
      final covers = Directory(p.join(root.path, 'memes', 'covers'));
      await covers.create();
      await File(p.join(covers.path, 'HORN.PNG')).writeAsBytes([...png, 1]);

      final saved = await setCoverFromFile(audio, await image('new.png', png));
      expect(saved, p.join(covers.path, 'Horn.png'));
      final entries = await covers.list().toList();
      expect(entries.map((e) => p.basename(e.path)), ['Horn.png']);
      expect(await File(saved).readAsBytes(), png);
    });

    test('refuses files that are not images', () async {
      await expectLater(
        setCoverFromFile(audio, await image('notes.png', 'hello'.codeUnits)),
        throwsA(isA<CoverException>().having((e) => e.problem, 'problem', CoverProblem.notImage)),
      );
      expect(Directory(p.join(root.path, 'memes', 'covers')).existsSync(), isFalse);
    });

    test('downloads an image and reports HTTP errors', () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      server.listen((request) {
        final response = request.response;
        if (request.uri.path == '/cover') {
          response.add(webp);
        } else {
          response.statusCode = HttpStatus.notFound;
        }
        response.close();
      });
      final base = 'http://${server.address.address}:${server.port}';

      final saved = await setCoverFromUrl(audio, Uri.parse('$base/cover'));
      expect(p.basename(saved), 'Horn.webp');
      expect(await File(saved).readAsBytes(), webp);

      await expectLater(
        setCoverFromUrl(audio, Uri.parse('$base/missing')),
        throwsA(
          isA<CoverException>()
              .having((e) => e.problem, 'problem', CoverProblem.download)
              .having((e) => e.detail, 'detail', contains('404')),
        ),
      );
    });
  });
}
