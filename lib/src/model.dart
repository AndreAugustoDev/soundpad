/// Domain models representing audio entities and the categories that group them.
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

/// [CategoryTab.name] of the root category: the sounds placed directly in the library folder.
const String rootCategoryName = '';

/// A soundboard category mapped to a directory on disk: a subdirectory of the library, or the library itself.
final class CategoryTab {
  /// Creates a category named [name] holding [sounds].
  const CategoryTab({required this.name, required this.sounds});

  /// Directory name serving as the category label, or [rootCategoryName] for the library folder itself.
  final String name;

  /// Whether this category holds the sounds placed directly in the library folder rather than in a subdirectory.
  bool get isRoot => name == rootCategoryName;

  /// Audio files discovered in this category's directory, sorted by name.
  final List<SoundItem> sounds;

  @override
  bool operator ==(Object other) {
    if (other is! CategoryTab || other.name != name || other.sounds.length != sounds.length) {
      return false;
    }
    for (var i = 0; i < sounds.length; i++) {
      if (other.sounds[i] != sounds[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(name, Object.hashAll(sounds));

  @override
  String toString() => 'CategoryTab($name, ${sounds.length} sounds)';
}

/// Returns `true` when both libraries hold the same categories in the same order.
bool sameLibrary(List<CategoryTab> a, List<CategoryTab> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
