import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:soundpad/ui/core/themes/theme.dart';

/// The effective text style of the widget showing [text].
TextStyle styleOf(WidgetTester tester, String text) => DefaultTextStyle.of(tester.element(find.text(text))).style;

void main() {
  test('shipped weights match the Inter files bundled in pubspec.yaml', () {
    // google_fonts finds a weight by its file name, <Family>-<Weight>.ttf.
    const weights = {'Regular': 400, 'SemiBold': 600};
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final files = RegExp('- \\S+/$fontName-(\\w+)\\.ttf').allMatches(pubspec).map((match) => match.group(1));
    expect({for (final file in files) weights[file]}, {for (final weight in shippedWeights) weight.value});
  });

  for (final brightness in Brightness.values) {
    group('${brightness.name} theme', () {
      final theme = buildTheme(brightness);

      test('text styles only use shipped weights', () {
        final styles = {
          'displayLarge': theme.textTheme.displayLarge,
          'displayMedium': theme.textTheme.displayMedium,
          'displaySmall': theme.textTheme.displaySmall,
          'headlineLarge': theme.textTheme.headlineLarge,
          'headlineMedium': theme.textTheme.headlineMedium,
          'headlineSmall': theme.textTheme.headlineSmall,
          'titleLarge': theme.textTheme.titleLarge,
          'titleMedium': theme.textTheme.titleMedium,
          'titleSmall': theme.textTheme.titleSmall,
          'bodyLarge': theme.textTheme.bodyLarge,
          'bodyMedium': theme.textTheme.bodyMedium,
          'bodySmall': theme.textTheme.bodySmall,
          'labelLarge': theme.textTheme.labelLarge,
          'labelMedium': theme.textTheme.labelMedium,
          'labelSmall': theme.textTheme.labelSmall,
        };
        for (final MapEntry(key: name, value: style) in styles.entries) {
          expect(shippedWeights, contains(style?.fontWeight), reason: name);
          expect(style?.fontFamily, familyOf(style?.fontWeight ?? FontWeight.w400), reason: name);
        }
      });

      testWidgets('buttons are SemiBold and menu items Regular', (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: Scaffold(
              body: Column(
                children: [
                  TextButton(onPressed: () {}, child: const Text('text')),
                  FilledButton(onPressed: () {}, child: const Text('filled')),
                  PopupMenuButton<int>(
                    itemBuilder: (_) => const [PopupMenuItem(value: 1, child: Text('item'))],
                    child: const Text('menu'),
                  ),
                ],
              ),
            ),
          ),
        );
        // Theme.of merges the typography's geometry under the text theme: the weights must survive it.
        final resolved = Theme.of(tester.element(find.text('text'))).textTheme;
        for (final style in [resolved.titleMedium, resolved.labelLarge, resolved.labelMedium, resolved.bodyLarge]) {
          expect(shippedWeights, contains(style?.fontWeight));
        }
        for (final label in ['text', 'filled']) {
          expect(styleOf(tester, label).fontWeight, FontWeight.w600);
          expect(styleOf(tester, label).fontFamily, familyOf(FontWeight.w600));
        }

        await tester.tap(find.text('menu'));
        await tester.pump(const Duration(milliseconds: 500));
        final item = styleOf(tester, 'item');
        expect(item.fontFamily, fontFamily);
        expect(item.fontWeight ?? FontWeight.w400, FontWeight.w400);
      });
    });
  }
}
