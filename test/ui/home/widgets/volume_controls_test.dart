import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:soundpad/data/repositories/playback/audio_engine.dart';
import 'package:soundpad/ui/core/localization/i18n.dart';
import 'package:soundpad/ui/core/themes/theme.dart';
import 'package:soundpad/ui/home/widgets/volume_controls.dart';

import '../../../data/repositories/playback/audio_engine_test.dart' show FakePlayer;

void main() {
  testWidgets('VolumeControls shows a second slider while the monitor plays', (tester) async {
    final output = FakePlayer()..devices = [(id: 'wasapi/{2}', name: 'CABLE Input')];
    final monitor = FakePlayer();
    final engine = AudioEngine.withPlayers(output, monitor);
    addTearDown(engine.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.dark),
        supportedLocales: supportedLocales,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: Scaffold(
          body: Center(child: VolumeControls(audio: engine)),
        ),
      ),
    );
    expect(find.byType(Slider), findsOneWidget);

    await engine.setOutputDevice('CABLE Input');
    await tester.pump();
    expect(find.byType(Slider), findsNWidgets(2));
    expect(find.byTooltip('Mute CABLE Input'), findsOneWidget);

    await tester.tap(find.byTooltip('Mute what you hear'));
    await tester.pump();
    expect((output.volume, monitor.volume), (0.8, 0.0));
    expect(find.byTooltip('Unmute what you hear'), findsOneWidget);

    engine.setMonitoring(false);
    await tester.pump();
    expect(find.byType(Slider), findsOneWidget);
  });

  testWidgets('compact VolumeControls are narrower and hide the percentage', (tester) async {
    final output = FakePlayer()..devices = [(id: 'wasapi/{2}', name: 'CABLE Input')];
    final engine = AudioEngine.withPlayers(output, FakePlayer());
    addTearDown(engine.dispose);
    await engine.setOutputDevice('CABLE Input');

    Future<double> widthOf({required bool compact}) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(Brightness.light),
          supportedLocales: supportedLocales,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: Scaffold(
            body: Center(
              child: VolumeControls(audio: engine, compact: compact),
            ),
          ),
        ),
      );
      return tester.getSize(find.byType(VolumeControls)).width;
    }

    final full = await widthOf(compact: false);
    expect(find.text('80%'), findsNWidgets(2));
    final compact = await widthOf(compact: true);
    expect(find.text('80%'), findsNothing);
    expect(find.byType(Slider), findsNWidgets(2));
    expect(compact, lessThan(full));
  });
}
