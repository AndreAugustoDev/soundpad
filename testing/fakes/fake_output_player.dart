/// An [OutputPlayer] that plays nothing, for tests of the audio engine and the widgets on it.
library;

import 'dart:async';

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
