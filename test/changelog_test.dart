import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Semantic Versioning 2.0.0: `MAJOR.MINOR.PATCH`, an optional pre-release and optional build metadata.
final RegExp semver = RegExp(
  r'^(0|[1-9]\d*)\.(0|[1-9]\d*)\.(0|[1-9]\d*)'
  r'(?:-((?:0|[1-9]\d*|\d*[a-zA-Z-][0-9a-zA-Z-]*)(?:\.(?:0|[1-9]\d*|\d*[a-zA-Z-][0-9a-zA-Z-]*))*))?'
  r'(?:\+([0-9a-zA-Z-]+(?:\.[0-9a-zA-Z-]+)*))?$',
);

/// The `MAJOR.MINOR.PATCH` numbers of [version], which must match [semver].
List<int> core(String version) => semver.firstMatch(version)!.groups([1, 2, 3]).map((n) => int.parse(n!)).toList();

/// Compares two versions by `MAJOR.MINOR.PATCH`, then a release after its pre-releases, then pre-releases as text.
int compareVersions(String a, String b) {
  final (ca, cb) = (core(a), core(b));
  for (var i = 0; i < 3; i++) {
    if (ca[i] != cb[i]) return ca[i].compareTo(cb[i]);
  }
  final (pa, pb) = (semver.firstMatch(a)!.group(4), semver.firstMatch(b)!.group(4));
  if (pa == pb) return 0;
  if (pa == null) return 1;
  if (pb == null) return -1;
  // Pre-releases compare identifier by identifier: numbers by value and below text, a shorter list first.
  final (ia, ib) = (pa.split('.'), pb.split('.'));
  for (var i = 0; i < ia.length && i < ib.length; i++) {
    final (na, nb) = (int.tryParse(ia[i]), int.tryParse(ib[i]));
    final order = switch ((na, nb)) {
      (final x?, final y?) => x.compareTo(y),
      (_?, null) => -1,
      (null, _?) => 1,
      _ => ia[i].compareTo(ib[i]),
    };
    if (order != 0) return order;
  }
  return ia.length.compareTo(ib.length);
}

void main() {
  final pubspecVersion = RegExp(
    r'^version:\s*(\S+)',
    multiLine: true,
  ).firstMatch(File('pubspec.yaml').readAsStringSync())?.group(1);
  final changelog = File('CHANGELOG.md').readAsLinesSync();
  final headings = changelog.where((line) => line.startsWith('## ')).toList();
  final released = [
    for (final heading in headings.skip(1))
      if (RegExp(r'^## \[([^\]]+)\] - (\d{4}-\d{2}-\d{2})$').firstMatch(heading) case final match?)
        (version: match.group(1)!, date: match.group(2)!),
  ];

  test('versions compare in Semantic Versioning order', () {
    const ordered = [
      '0.9.0',
      '0.10.0',
      '1.0.0-alpha',
      '1.0.0-alpha.1',
      '1.0.0-alpha.beta',
      '1.0.0-beta',
      '1.0.0-beta.2',
      '1.0.0-beta.11',
      '1.0.0-rc.1',
      '1.0.0',
      '1.0.1',
      '1.1.0',
      '2.0.0',
    ];
    for (var i = 1; i < ordered.length; i++) {
      expect(compareVersions(ordered[i], ordered[i - 1]), greaterThan(0), reason: '${ordered[i]} > ${ordered[i - 1]}');
    }
    expect(compareVersions('1.2.3', '1.2.3'), 0);
    for (final invalid in ['1.2', '01.2.3', '1.2.3-', 'v1.2.3']) {
      expect(semver.hasMatch(invalid), isFalse, reason: invalid);
    }
  });

  test('the pubspec version follows Semantic Versioning', () {
    expect(pubspecVersion, isNotNull);
    expect(semver.hasMatch(pubspecVersion!), isTrue, reason: pubspecVersion);
  });

  test('the changelog starts with Unreleased, then versions with their dates, newest first', () {
    expect(headings.first, '## [Unreleased]');
    // Every other heading is a release in the `## [1.2.0] - 2026-12-08` form.
    expect(released, hasLength(headings.length - 1), reason: headings.join('\n'));
    for (final (:version, :date) in released) {
      expect(semver.hasMatch(version), isTrue, reason: version);
      expect(version, isNot(contains('+')), reason: 'build metadata does not name a release: $version');
      expect(DateTime.tryParse(date), isNotNull, reason: date);
    }
    for (var i = 1; i < released.length; i++) {
      expect(compareVersions(released[i - 1].version, released[i].version), greaterThan(0));
      expect(released[i - 1].date.compareTo(released[i].date), greaterThanOrEqualTo(0));
    }
  });

  test('changelog sections use the Keep a Changelog kinds of change', () {
    const kinds = {'Added', 'Changed', 'Deprecated', 'Removed', 'Fixed', 'Security'};
    for (final line in changelog.where((line) => line.startsWith('### '))) {
      expect(kinds, contains(line.substring(4)), reason: line);
    }
  });

  test('every changelog heading has its link at the bottom', () {
    for (final heading in headings) {
      final name = RegExp(r'^## \[([^\]]+)\]').firstMatch(heading)?.group(1);
      expect(changelog, anyElement(startsWith('[$name]: https://')), reason: heading);
    }
  });

  test('the pubspec version is not older than the last release', () {
    if (released.isEmpty || pubspecVersion == null) return;
    final version = pubspecVersion.split('+').first;
    expect(compareVersions(version, released.first.version), greaterThanOrEqualTo(0));
  });
}
