import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:soundpad/ui/core/themes/theme.dart';

/// Loads the bundled fonts before any test runs, as the app does before its first frame: a font that finished
/// loading during a widget test would schedule a relayout after the test ends.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  // Loading reads the asset bundle, which needs the binding. The binding also answers every HTTP request with
  // 400; tests that start their own local server (covers) need the real client, so that override is removed.
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;
  await loadFonts();
  await testMain();
}
