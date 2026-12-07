import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:soundpad/src/audio.dart';
import 'package:soundpad/src/i18n.dart';
import 'package:soundpad/src/panels.dart';
import 'package:soundpad/src/theme.dart';

import 'audio_test.dart' show FakePlayer;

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
}
