/// Setting a sound's cover: from an image file or a web address, saved in its category's covers folder.
///
/// The image's format comes from its first bytes, not from its name or the server's word, so a web page or a
/// renamed file is refused instead of saved as a broken cover. A new cover replaces every other image with the
/// sound's stem in the covers folder, so exactly one is left to pair.
library;

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:logging/logging.dart';
import 'package:path/path.dart' as p;

import '../../../utils/io.dart';
import '../../services/library_scanner.dart';

final Logger _log = Logger('covers');

/// Largest cover accepted, in bytes.
const int maxCoverBytes = 20 * 1024 * 1024;

/// How long a download may take before it is abandoned.
const Duration downloadTimeout = Duration(seconds: 30);

/// Why a cover could not be set.
enum CoverProblem {
  /// The data is not a PNG, JPEG or WebP image.
  notImage,

  /// The image is larger than [maxCoverBytes].
  tooLarge,

  /// The download failed: no connection, an HTTP error or a timeout.
  download,

  /// The image could not be read or the cover could not be written.
  file,
}

/// A cover that could not be set, with the [problem] and the operating system's or server's [detail].
final class CoverException implements Exception {
  /// Creates the exception for [problem], described by [detail].
  const CoverException(this.problem, [this.detail = '']);

  /// What went wrong.
  final CoverProblem problem;

  /// The cause, from the operating system or the server; empty when [problem] says it all.
  final String detail;

  @override
  String toString() => 'CoverException(${problem.name}: $detail)';
}

/// The extension of the image format [bytes] start with (`png`, `jpg` or `webp`), or `null` for anything else.
String? sniffImageExtension(List<int> bytes) {
  bool startsWith(List<int> prefix, [int offset = 0]) {
    if (bytes.length < offset + prefix.length) return false;
    for (var i = 0; i < prefix.length; i++) {
      if (bytes[offset + i] != prefix[i]) return false;
    }
    return true;
  }

  if (startsWith(const [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A])) return 'png';
  if (startsWith(const [0xFF, 0xD8, 0xFF])) return 'jpg';
  // RIFF....WEBP
  if (startsWith(const [0x52, 0x49, 0x46, 0x46]) && startsWith(const [0x57, 0x45, 0x42, 0x50], 8)) return 'webp';
  return null;
}

/// The web address in [text] if a cover can be downloaded from it (`http` or `https` with a host), else `null`.
Uri? parseCoverUrl(String text) {
  final uri = Uri.tryParse(text.trim());
  if (uri == null || !(uri.isScheme('http') || uri.isScheme('https')) || uri.host.isEmpty) return null;
  return uri;
}

/// Where a new cover comes from, as typed or picked in the cover dialog.
sealed class CoverSource {
  const CoverSource();
}

/// A cover downloaded from [url].
final class UrlCoverSource extends CoverSource {
  /// Creates the source downloading [url].
  const UrlCoverSource(this.url);

  /// The `http` or `https` address of the image.
  final Uri url;
}

/// A cover copied from the image file at [path].
final class FileCoverSource extends CoverSource {
  /// Creates the source copying [path].
  const FileCoverSource(this.path);

  /// Absolute path of the image file.
  final String path;
}

/// Reads [text] as a cover source: a web address ([parseCoverUrl]), a `file:` URI, or an absolute file path,
/// with the quotes Windows' "Copy as path" adds removed. `null` for anything else.
CoverSource? parseCoverSource(String text) {
  var trimmed = text.trim();
  if (trimmed.length >= 2 && trimmed.startsWith('"') && trimmed.endsWith('"')) {
    trimmed = trimmed.substring(1, trimmed.length - 1).trim();
  }
  if (parseCoverUrl(trimmed) case final url?) return UrlCoverSource(url);
  if (trimmed.startsWith('file:')) {
    try {
      return FileCoverSource(Uri.parse(trimmed).toFilePath());
    } on Object {
      return null;
    }
  }
  return trimmed.isNotEmpty && p.isAbsolute(trimmed) ? FileCoverSource(p.normalize(trimmed)) : null;
}

/// Sets the cover of the sound at [audioPath] from [source]; returns the saved cover's path.
///
/// Throws a [CoverException].
Future<String> setCover(String audioPath, CoverSource source) => switch (source) {
  UrlCoverSource(:final url) => setCoverFromUrl(audioPath, url),
  FileCoverSource(:final path) => setCoverFromFile(audioPath, path),
};

/// Sets the image at [imagePath] as the cover of the sound at [audioPath]; returns the saved cover's path.
///
/// Throws a [CoverException].
Future<String> setCoverFromFile(String audioPath, String imagePath) async {
  final file = File(imagePath);
  final Uint8List bytes;
  try {
    if (await file.length() > maxCoverBytes) throw const CoverException(CoverProblem.tooLarge);
    bytes = await file.readAsBytes();
  } on FileSystemException catch (err) {
    _log.warning('Failed to read cover image $imagePath', err);
    throw CoverException(CoverProblem.file, err.detail);
  }
  return _save(audioPath, bytes);
}

/// Downloads the image at [url] and sets it as the cover of the sound at [audioPath]; returns the saved cover's
/// path.
///
/// Throws a [CoverException]. [client] is closed afterwards; tests pass their own.
Future<String> setCoverFromUrl(String audioPath, Uri url, {HttpClient? client}) async {
  final http = client ?? (HttpClient()..connectionTimeout = const Duration(seconds: 10));
  try {
    final bytes = await _download(http, url).timeout(downloadTimeout);
    return await _save(audioPath, bytes);
  } on TimeoutException {
    _log.warning('Timed out downloading cover $url');
    throw const CoverException(CoverProblem.download, 'timeout');
  } on IOException catch (err) {
    _log.warning('Failed to download cover $url', err);
    throw CoverException(CoverProblem.download, err is HttpException ? err.message : '$err');
  } finally {
    http.close(force: true);
  }
}

/// Fetches [url] with [http], refusing error responses and bodies over [maxCoverBytes].
Future<Uint8List> _download(HttpClient http, Uri url) async {
  final request = await http.getUrl(url);
  final response = await request.close();
  if (response.statusCode < 200 || response.statusCode >= 300) {
    // Drain the body so the connection is released.
    await response.drain<void>();
    throw CoverException(CoverProblem.download, 'HTTP ${response.statusCode} ${response.reasonPhrase}'.trim());
  }
  if (response.contentLength > maxCoverBytes) throw const CoverException(CoverProblem.tooLarge);
  final bytes = BytesBuilder(copy: false);
  await for (final chunk in response) {
    bytes.add(chunk);
    if (bytes.length > maxCoverBytes) throw const CoverException(CoverProblem.tooLarge);
  }
  return bytes.takeBytes();
}

/// Writes [bytes] as the cover of [audioPath] and removes the images it replaces.
///
/// The bytes go to a temporary file first, which takes the cover's name once every image with the sound's stem is
/// gone. Writing straight to the cover's name would, on a case-insensitive disk with a case-sensitive path
/// comparison (macOS), land in an old `Horn.PNG` that the cleanup then removes as another cover; and a failed
/// write would leave a broken cover behind.
Future<String> _save(String audioPath, Uint8List bytes) async {
  final extension = sniffImageExtension(bytes);
  if (extension == null) throw const CoverException(CoverProblem.notImage);

  final dir = Directory(coversDirOf(audioPath));
  final stem = p.basenameWithoutExtension(audioPath);
  final target = p.join(dir.path, '$stem.$extension');
  // Not an image extension, so neither the scanner nor the cleanup below takes it for a cover.
  final temporary = File(p.join(dir.path, '.$stem.$extension.part'));
  try {
    await dir.create(recursive: true);
    await temporary.writeAsBytes(bytes, flush: true);
    await for (final entity in dir.list(followLinks: false)) {
      final ext = p.extension(entity.path).toLowerCase();
      if (entity is File &&
          p.basenameWithoutExtension(entity.path).toLowerCase() == stem.toLowerCase() &&
          supportedImageExtensions.contains(ext.isEmpty ? '' : ext.substring(1))) {
        await entity.delete();
        _log.info('Removed replaced cover ${entity.path}');
      }
    }
    await temporary.rename(target);
  } on FileSystemException catch (err) {
    _log.warning('Failed to save cover $target', err);
    await _deleteQuietly(temporary);
    throw CoverException(CoverProblem.file, err.detail);
  }
  _log.info('Saved cover $target');
  return target;
}

/// Removes [file] if it exists, logging a failure instead of throwing: used while already reporting another one.
Future<void> _deleteQuietly(File file) async {
  try {
    if (await file.exists()) await file.delete();
  } on FileSystemException catch (err) {
    _log.warning('Failed to remove ${file.path}', err);
  }
}
