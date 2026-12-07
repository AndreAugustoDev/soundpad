/// Name rules shared by sorting, search and renaming: folding, natural order and valid file names.
///
/// Names are checked against the strictest of the three systems (Windows), so a library renamed on one
/// computer still opens on another.
///
/// Pure data: this library must not import Flutter, audio or I/O packages.
library;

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

/// Characters no file name may hold on Windows, besides control characters.
const String forbiddenNameCharacters = r'\/:*?"<>|';

/// Device names Windows reserves, with or without an extension.
final RegExp _reservedName = RegExp(r'^(con|prn|aux|nul|com[1-9]|lpt[1-9])$', caseSensitive: false);

/// Whether [name] can be a sound's new name (its file name without the extension).
///
/// It must not be blank, hold [forbiddenNameCharacters] or control characters, end with a dot or a space, be a
/// reserved device name such as `CON`, or be longer than 200 characters.
bool isValidSoundName(String name) {
  if (name.trim().isEmpty || name.length > 200) return false;
  if (name.endsWith('.') || name.endsWith(' ')) return false;
  if (_reservedName.hasMatch(name)) return false;
  for (final unit in name.codeUnits) {
    if (unit < 0x20 || forbiddenNameCharacters.codeUnits.contains(unit)) return false;
  }
  return true;
}
