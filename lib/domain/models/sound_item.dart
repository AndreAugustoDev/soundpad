/// A sound of the library: an audio file and its cover.
///
/// Pure data: this library must not import Flutter, audio or I/O packages.
library;

/// An individual audio track located on the local filesystem.
final class SoundItem {
  /// Creates a sound with its display [name], audio [path] and optional cover [imagePath].
  const SoundItem({required this.name, required this.path, this.imagePath});

  /// Display name derived from the file stem.
  final String name;

  /// Absolute path to the audio file.
  final String path;

  /// Absolute path to the cover image paired with this track, if any.
  final String? imagePath;

  @override
  bool operator ==(Object other) =>
      other is SoundItem && other.name == name && other.path == path && other.imagePath == imagePath;

  @override
  int get hashCode => Object.hash(name, path, imagePath);

  @override
  String toString() => 'SoundItem($name, $path, cover: $imagePath)';
}
