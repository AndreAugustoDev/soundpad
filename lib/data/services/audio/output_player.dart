/// One player on one output device: the part of the audio backend the engine uses, so tests can stand in for it.
library;

import 'dart:async';

/// An output device: the backend's [id] (`wasapi/{..}` for mpv, with its driver before the slash) and the
/// system's [name] for it, which is what the user sees and what is saved.
typedef OutputDevice = ({String id, String name});

/// One player on one output device: the part of the audio backend that `AudioEngine` uses.
abstract interface class OutputPlayer {
  /// The output devices the backend knows, without the system default; empty until it has listed them.
  List<OutputDevice> get devices;

  /// Emits the device list each time it changes.
  Stream<List<OutputDevice>> get deviceChanges;

  /// Position in the open file.
  Duration get position;

  /// Length of the open file, or `null` while unknown.
  Duration? get duration;

  /// Emits when the open file plays to its end.
  Stream<void> get finished;

  /// Emits the cause when the open file cannot play at all, as for a missing or unreadable file.
  Stream<String> get failures;

  /// Opens the file at [path] and plays it from the start, replacing the file playing.
  Future<void> open(String path);

  /// Stops and closes the open file.
  Future<void> stop();

  /// Sets the volume, from 0 (silent) to 1.
  Future<void> setVolume(double volume);

  /// Plays through the device with [id] from now on, or the system default when it is `null`.
  Future<void> setDevice(String? id);

  /// Frees the player.
  Future<void> dispose();
}
