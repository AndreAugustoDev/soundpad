/// The library's shortcuts file, [shortcutsFileName]: the keys bound to its sounds, read and written as text.
///
/// The file lists the keys of the sounds placed directly in the library, then each category (tab) with the keys
/// of its sounds, by file name, and can be edited by hand:
///
/// ```yaml
/// bell.mp3: Ctrl+Alt+0
/// memes:
///   airhorn.mp3: Ctrl+Alt+1
/// music:
///   intro.flac: F9
/// ```
///
/// Keys are modifiers ([Shortcut.parse] reads `Ctrl`, `Alt`, `Shift` and `Meta`, also written `Win`, `Cmd` or
/// `Super`) and one key, joined by `+`. `HotkeyBindings` reads the file and writes it when the app changes them.
library;

import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart';

import '../../../domain/models/shortcut.dart';

/// Name of the shortcuts file in the library folder.
const String shortcutsFileName = 'shortcuts.yml';

/// The key of the sound at [audioPath] in [shortcutsFileName]: its path inside [library], with `/` separators.
String libraryKey(String library, String audioPath) => p.posix.joinAll(p.split(p.relative(audioPath, from: library)));

/// Reads the bindings in a [shortcutsFileName]'s [contents], keyed by library path (`category/file`, or `file` for a
/// sound placed directly in the library). Entries that are neither a file name with a combination [Shortcut.parse]
/// reads nor a category holding such entries are skipped and reported to [onInvalid].
Map<String, Shortcut> parseShortcutsFile(String contents, {void Function(String entry)? onInvalid}) {
  final Object? document;
  try {
    document = loadYaml(contents);
  } on YamlException catch (err) {
    onInvalid?.call(err.message);
    return {};
  }
  if (document == null) return {};
  if (document is! YamlMap) {
    onInvalid?.call('$document');
    return {};
  }
  final bindings = <String, Shortcut>{};
  for (final MapEntry(key: category, value: sounds) in document.entries) {
    // A file name with its keys at the top level is a sound placed directly in the library.
    if (category is String && category.isNotEmpty && sounds is String) {
      if (Shortcut.parse(sounds) case final shortcut?) {
        bindings[category] = shortcut;
      } else {
        onInvalid?.call('$category: $sounds');
      }
      continue;
    }
    if (category is! String || category.isEmpty || sounds is! YamlMap) {
      onInvalid?.call('$category: $sounds');
      continue;
    }
    for (final MapEntry(key: file, value: keys) in sounds.entries) {
      final shortcut = keys is String ? Shortcut.parse(keys) : null;
      if (file is String && file.isNotEmpty && shortcut != null) {
        bindings['$category/$file'] = shortcut;
      } else {
        onInvalid?.call('$category/$file: $keys');
      }
    }
  }
  return bindings;
}

/// The contents of a [shortcutsFileName] holding [bindings], after a comment on the format: the sounds placed
/// directly in the library first, then one block per category, each sorted by name.
String writeShortcutsFile(Map<String, Shortcut> bindings) {
  final root = <String, Shortcut>{};
  final byCategory = <String, Map<String, Shortcut>>{};
  for (final MapEntry(key: path, value: shortcut) in bindings.entries) {
    final slash = path.indexOf('/');
    if (slash < 0) {
      root[path] = shortcut;
    } else {
      (byCategory[path.substring(0, slash)] ??= {})[path.substring(slash + 1)] = shortcut;
    }
  }
  final buffer = StringBuffer()
    ..writeln('# Soundpad keyboard shortcuts, active in every app:')
    ..writeln('# <file in the library folder>: <keys>')
    ..writeln('# <category>:')
    ..writeln('#   <file>: <keys>')
    ..writeln('# Keys: Ctrl, Alt, Shift, Meta (Win/Cmd/Super) and one key such as A, 1, F9, Num5, Space, Up.');
  for (final file in root.keys.toList()..sort()) {
    buffer.writeln('${_quote(file)}: ${root[file]?.text}');
  }
  for (final category in byCategory.keys.toList()..sort()) {
    buffer.writeln('${_quote(category)}:');
    final sounds = byCategory[category] ?? const {};
    for (final file in sounds.keys.toList()..sort()) {
      buffer.writeln('  ${_quote(file)}: ${sounds[file]?.text}');
    }
  }
  return buffer.toString();
}

/// [name] as a double-quoted YAML key: names may hold `:`, `#` or start with characters YAML reads as syntax.
String _quote(String name) => '"${name.replaceAll(r'\', r'\\').replaceAll('"', r'\"')}"';
