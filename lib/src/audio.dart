/// Audio engine wrapping a single `media_kit` [Player]: playback lifecycle, volume, mute and position.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:logging/logging.dart';
import 'package:media_kit/media_kit.dart';

final Logger _log = Logger('audio');

/// How often listeners hear about the playback position while a track plays (~20 Hz).
const Duration playbackTick = Duration(milliseconds: 50);

/// Elapsed time and, when the decoder knows it, total length of the active track.
typedef PlaybackPosition = ({Duration elapsed, Duration? total});

/// Owns the output player and the active track.
///
/// Notifies listeners when a track starts or stops and when volume or mute change. The playback position is
/// published separately through [progress], every [playbackTick] while a track plays, so only progress
/// widgets rebuild at that rate.
class AudioEngine extends ChangeNotifier {
  /// Creates the engine with a normalized [initialVolume] in `0.0..1.0`.
  AudioEngine({double initialVolume = 0.8}) : _volume = initialVolume.clamp(0.0, 1.0) {
    try {
      final player = Player();
      _subscriptions.addAll([
        player.stream.completed.listen(_onCompleted),
        player.stream.error.listen((error) => _log.severe('Playback error: $error')),
      ]);
      _player = player;
    } on Object catch (err, stack) {
      _log.severe('Failed to initialize the audio player; playback is disabled', err, stack);
    }
  }

  /// Creates an engine without an output player: nothing plays, everything else works. For tests and
  /// previews.
  AudioEngine.disabled({double initialVolume = 0.8}) : _volume = initialVolume.clamp(0.0, 1.0);

  Player? _player;
  final List<StreamSubscription<Object?>> _subscriptions = [];
  Timer? _ticker;
  String? _currentPath;
  double _volume;
  bool _muted = false;

  /// Path of the track currently playing, if any.
  String? get currentPath => _currentPath;

  /// Whether a track is playing.
  bool get isPlaying => _currentPath != null;

  /// Master volume in `0.0..1.0`, kept while muted.
  double get volume => _volume;

  /// Whether output is muted; unmuting restores [volume].
  bool get isMuted => _muted;

  final ValueNotifier<PlaybackPosition?> _progress = ValueNotifier(null);

  /// Elapsed time and length of the active track, updated every [playbackTick]; `null` when nothing plays.
  ValueListenable<PlaybackPosition?> get progress => _progress;

  /// Reads the position from the player.
  PlaybackPosition? _readPosition() {
    final player = _player;
    if (player == null || _currentPath == null) return null;
    final total = player.state.duration;
    return (elapsed: player.state.position, total: total > Duration.zero ? total : null);
  }

  /// Plays the file at [path], replacing whatever is playing.
  Future<void> play(String path) async {
    final player = _player;
    if (player == null) {
      _log.warning('Audio output is not available');
      return;
    }
    _currentPath = path;
    _startTicker();
    notifyListeners();
    try {
      await player.setVolume(_effectiveVolume * 100);
      await player.open(Media(path));
      _log.info('Started playback of $path');
    } on Object catch (err, stack) {
      _log.severe('Failed to play $path', err, stack);
      if (_currentPath == path) _clear();
    }
  }

  /// Stops playback immediately.
  Future<void> stop() async {
    if (_currentPath == null) return;
    _clear();
    try {
      await _player?.stop();
    } on Object catch (err, stack) {
      _log.warning('Failed to stop playback', err, stack);
    }
  }

  /// Sets the master volume, clamped to `0.0..1.0`.
  void setVolume(double volume) {
    _volume = volume.clamp(0.0, 1.0);
    _applyVolume();
  }

  /// Mutes or unmutes output without losing the configured volume.
  void setMuted(bool muted) {
    _muted = muted;
    _applyVolume();
  }

  double get _effectiveVolume => _muted ? 0 : _volume;

  void _applyVolume() {
    notifyListeners();
    final player = _player;
    if (player == null) return;
    player.setVolume(_effectiveVolume * 100).catchError((Object err) {
      _log.warning('Failed to set volume', err);
    });
  }

  void _onCompleted(bool completed) {
    if (completed && _currentPath != null) {
      _log.fine('Playback finished; reverting to the stopped state');
      _clear();
    }
  }

  /// Forgets the active track and stops the position ticker.
  void _clear() {
    _currentPath = null;
    _ticker?.cancel();
    _ticker = null;
    _progress.value = null;
    notifyListeners();
  }

  void _startTicker() {
    _progress.value = (elapsed: Duration.zero, total: null);
    _ticker ??= Timer.periodic(playbackTick, (_) => _progress.value = _readPosition());
  }

  @override
  void dispose() {
    _ticker?.cancel();
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    _player?.dispose();
    _progress.dispose();
    super.dispose();
  }
}
