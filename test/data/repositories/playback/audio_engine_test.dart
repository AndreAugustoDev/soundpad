import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:soundpad/data/repositories/playback/audio_engine.dart';
import 'package:soundpad/data/services/audio/output_player.dart';

/// Records what the engine asks of a player and lets the test emit its events.
class FakePlayer implements OutputPlayer {
  @override
  List<OutputDevice> devices = [];

  final StreamController<List<OutputDevice>> deviceEvents = StreamController.broadcast();
  final StreamController<void> finishedEvents = StreamController.broadcast();
  final StreamController<String> failureEvents = StreamController.broadcast();

  String? opened;
  String? device;
  double? volume;
  int stops = 0;
  bool disposed = false;

  @override
  Duration position = Duration.zero;

  @override
  Duration? duration;

  @override
  Stream<List<OutputDevice>> get deviceChanges => deviceEvents.stream;

  @override
  Stream<void> get finished => finishedEvents.stream;

  @override
  Stream<String> get failures => failureEvents.stream;

  @override
  Future<void> open(String path) async => opened = path;

  @override
  Future<void> stop() async {
    opened = null;
    stops++;
  }

  @override
  Future<void> setVolume(double volume) async => this.volume = volume;

  @override
  Future<void> setDevice(String? id) async => device = id;

  @override
  Future<void> dispose() async => disposed = true;
}

void main() {
  late FakePlayer output;
  late FakePlayer monitor;
  late AudioEngine engine;

  setUp(() {
    output = FakePlayer()
      ..devices = [
        (id: 'wasapi/{1}', name: 'Speakers'),
        (id: 'wasapi/{2}', name: 'CABLE Input'),
        (id: 'openal', name: 'Default (openal)'),
      ];
    monitor = FakePlayer();
    engine = AudioEngine.withPlayers(output, monitor);
  });
  tearDown(() => engine.dispose());

  test('lists the devices of the first driver and switches by name', () async {
    expect(engine.outputDevices(), ['Speakers', 'CABLE Input']);

    await engine.setOutputDevice('CABLE Input');
    expect(output.device, 'wasapi/{2}');
    expect(engine.outputDevice, 'CABLE Input');

    await expectLater(engine.setOutputDevice('Default (openal)'), throwsA(isA<AudioDeviceException>()));
    await engine.setOutputDevice(null);
    expect(output.device, isNull);
    expect(engine.outputDevice, isNull);
  });

  test('the monitor repeats the sound only while another device is chosen and monitoring is on', () async {
    await engine.play('a.mp3');
    expect(output.opened, 'a.mp3');
    expect(monitor.opened, isNull);

    await engine.setOutputDevice('CABLE Input');
    await engine.play('b.mp3');
    expect(output.opened, 'b.mp3');
    expect(monitor.opened, 'b.mp3');

    engine.setMonitoring(false);
    await pumpEventQueue();
    expect(monitor.opened, isNull);
    await engine.play('c.mp3');
    expect(monitor.opened, isNull);

    engine.setMonitoring(true);
    await engine.play('d.mp3');
    await engine.stop();
    expect(output.opened, isNull);
    expect(monitor.opened, isNull);
    expect(engine.isPlaying, isFalse);
  });

  test('the output and the monitor have their own volume and mute, apart from the engine listeners', () async {
    expect((output.volume, monitor.volume), (0.8, 0.8));
    var engineNotified = 0;
    var levelsNotified = 0;
    var monitorLevelsNotified = 0;
    engine.addListener(() => engineNotified++);
    engine.levels.addListener(() => levelsNotified++);
    engine.monitorLevels.addListener(() => monitorLevelsNotified++);

    engine.setVolume(0.5);
    engine.setMuted(true);
    expect((output.volume, monitor.volume), (0.0, 0.8));
    engine.setMuted(false);
    expect((output.volume, monitor.volume), (0.5, 0.8));
    expect(engine.levels.value, (volume: 0.5, muted: false));

    engine.setMonitorVolume(1.5);
    expect((output.volume, monitor.volume), (0.5, 1.0));
    engine.setMonitorMuted(true);
    expect((output.volume, monitor.volume), (0.5, 0.0));
    expect(engine.monitorLevels.value, (volume: 1.0, muted: true));
    engine.setMonitorMuted(false);
    expect(monitor.volume, 1.0);

    expect((levelsNotified, monitorLevelsNotified), (3, 3));
    expect(engineNotified, 0);
  });

  test('the monitor is active only while monitoring and another device is chosen', () async {
    expect(engine.monitorActive, isFalse);
    await engine.setOutputDevice('CABLE Input');
    expect(engine.monitorActive, isTrue);
    engine.setMonitoring(false);
    expect(engine.monitorActive, isFalse);
  });

  test('the end of the file or a failure stops playback; a monitor failure does not', () async {
    await engine.setOutputDevice('CABLE Input');
    await engine.play('a.mp3');
    monitor.failureEvents.add('cannot decode');
    await pumpEventQueue();
    expect(engine.currentPath, 'a.mp3');

    output.finishedEvents.add(null);
    await pumpEventQueue();
    expect(engine.isPlaying, isFalse);
    expect(monitor.opened, isNull);

    await engine.play('missing.mp3');
    output.failureEvents.add('Cannot open file');
    await pumpEventQueue();
    expect(engine.isPlaying, isFalse);
  });

  test('publishes the position of the output while a track plays', () async {
    output
      ..position = const Duration(seconds: 2)
      ..duration = const Duration(seconds: 9);
    await engine.play('a.mp3');
    await Future<void>.delayed(playbackTick * 2);
    expect(engine.progress.value, (elapsed: const Duration(seconds: 2), total: const Duration(seconds: 9)));
    await engine.stop();
    expect(engine.progress.value, isNull);
  });

  test('disposing frees both players', () {
    final output = FakePlayer();
    final monitor = FakePlayer();
    AudioEngine.withPlayers(output, monitor).dispose();
    expect((output.disposed, monitor.disposed), (true, true));
  });
}
