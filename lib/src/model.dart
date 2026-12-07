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

/// Plain letters and the Latin letters with diacritics that fold to them.
const Map<String, String> _diacritics = {
  'a': 'àáâãäåāăą',
  'c': 'çćč',
  'd': 'ďđ',
  'e': 'èéêëēęě',
  'i': 'ìíîïī',
  'l': 'ł',
  'n': 'ñńň',
  'o': 'òóôõöøōő',
  's': 'śšş',
  't': 'ţť',
  'u': 'ùúûüūůű',
  'y': 'ýÿ',
  'z': 'žźż',
};

final Map<int, int> _folds = {
  for (final MapEntry(key: plain, value: letters) in _diacritics.entries)
    for (final unit in letters.codeUnits) unit: plain.codeUnitAt(0),
};

/// [text] in lowercase and without diacritics, so `Cabeça` and `cabeca` compare equal: for search and sorting.
String foldName(String text) {
  final lower = text.toLowerCase();
  final buffer = StringBuffer();
  for (final unit in lower.codeUnits) {
    buffer.writeCharCode(_folds[unit] ?? unit);
  }
  return buffer.toString();
}

bool _isDigit(int unit) => unit >= 0x30 && unit <= 0x39;

/// Orders names as people read them: ignoring case and diacritics, and with runs of digits compared by value,
/// so `sound 2` comes before `sound 10`. Names that fold to the same text fall back to plain code-unit order, so
/// the order is total and stable.
int compareNames(String a, String b) {
  final x = foldName(a);
  final y = foldName(b);
  var i = 0;
  var j = 0;
  while (i < x.length && j < y.length) {
    final cx = x.codeUnitAt(i);
    final cy = y.codeUnitAt(j);
    if (_isDigit(cx) && _isDigit(cy)) {
      final startX = i;
      final startY = j;
      while (i < x.length && _isDigit(x.codeUnitAt(i))) {
        i++;
      }
      while (j < y.length && _isDigit(y.codeUnitAt(j))) {
        j++;
      }
      // Compare the numbers without leading zeros (keeping one digit): a longer run is larger, then digit by
      // digit. Indices only, since sorting calls this for every pair it compares.
      var fromX = startX;
      while (fromX < i - 1 && x.codeUnitAt(fromX) == 0x30) {
        fromX++;
      }
      var fromY = startY;
      while (fromY < j - 1 && y.codeUnitAt(fromY) == 0x30) {
        fromY++;
      }
      final byLength = (i - fromX).compareTo(j - fromY);
      if (byLength != 0) return byLength;
      for (var k = 0; k < i - fromX; k++) {
        final byDigit = x.codeUnitAt(fromX + k).compareTo(y.codeUnitAt(fromY + k));
        if (byDigit != 0) return byDigit;
      }
      continue;
    }
    if (cx != cy) return cx.compareTo(cy);
    i++;
    j++;
  }
  final byRest = (x.length - i).compareTo(y.length - j);
  return byRest != 0 ? byRest : a.compareTo(b);
}

/// Returns `true` when both libraries hold the same categories in the same order.
bool sameLibrary(List<CategoryTab> a, List<CategoryTab> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
