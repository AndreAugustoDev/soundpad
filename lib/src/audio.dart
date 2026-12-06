/// Audio engine on SoLoud (`flutter_soloud`): playback lifecycle, volume, mute and position.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_soloud/flutter_soloud.dart';
import 'package:logging/logging.dart';

final Logger _log = Logger('audio');

/// How often listeners hear about the playback position while a track plays (~20 Hz).
const Duration playbackTick = Duration(milliseconds: 50);

/// Elapsed time and, when the decoder knows it, total length of the active track.
typedef PlaybackPosition = ({Duration elapsed, Duration? total});

/// Owns the audio output and the active track: one track plays at a time.
///
/// Notifies listeners when a track starts or stops and when volume or mute change. The playback position is
/// published separately through [progress], every [playbackTick] while a track plays, so only progress
/// widgets rebuild at that rate.
class AudioEngine extends ChangeNotifier {
  AudioEngine._(this._soloud, double initialVolume) : _volume = initialVolume.clamp(0.0, 1.0);

  /// Creates an engine without audio output: nothing plays, everything else works. For tests and previews.
  AudioEngine.disabled({double initialVolume = 0.8}) : this._(null, initialVolume);

  /// Starts the audio output and creates the engine with a normalized [initialVolume] in `0.0..1.0`.
  ///
  /// When the output cannot start, the failure is logged and the engine is disabled, as [AudioEngine.disabled].
  static Future<AudioEngine> start({double initialVolume = 0.8}) async {
    final soloud = SoLoud.instance;
    try {
      await soloud.init();
    } on Object catch (err, stack) {
      _log.severe('Failed to start the audio output; playback is disabled', err, stack);
      return AudioEngine.disabled(initialVolume: initialVolume);
    }
    return AudioEngine._(soloud, initialVolume).._applyVolume();
  }

  final SoLoud? _soloud;
  Timer? _ticker;
  String? _currentPath;
  double _volume;
  bool _muted = false;

  /// The loaded file of the active track, its playing voice and its length.
  AudioSource? _source;
  SoundHandle? _handle;
  Duration? _length;
  StreamSubscription<void>? _finished;

  /// Incremented by every [play] and [stop], so a file that finishes loading after either is dropped.
  int _generation = 0;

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

  /// Plays the file at [path], replacing whatever is playing.
  Future<void> play(String path) async {
    final soloud = _soloud;
    if (soloud == null) {
      _log.warning('Audio output is not available');
      return;
    }
    final generation = ++_generation;
    await _release();
    _currentPath = path;
    _startTicker();
    notifyListeners();
    try {
      // Streamed from disk: playback starts without decoding the whole file first.
      final source = await soloud.loadFile(path, mode: LoadMode.disk);
      if (generation != _generation) {
        await soloud.disposeSource(source);
        return;
      }
      _source = source;
      final length = soloud.getLength(source);
      _length = length > Duration.zero ? length : null;
      _finished = source.allInstancesFinished.listen((_) => _onFinished(generation));
      _handle = soloud.play(source);
      _log.info('Started playback of $path');
    } on Object catch (err, stack) {
      _log.severe('Failed to play $path', err, stack);
      if (generation == _generation) {
        _clear();
        await _release();
      }
    }
  }

  /// Stops playback immediately.
  Future<void> stop() async {
    if (_currentPath == null) return;
    _generation++;
    _clear();
    await _release();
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
    final soloud = _soloud;
    if (soloud == null) return;
    try {
      soloud.setGlobalVolume(_effectiveVolume);
    } on Object catch (err, stack) {
      _log.warning('Failed to set the volume', err, stack);
    }
  }

  /// Reads the position of the playing voice.
  PlaybackPosition? _readPosition() {
    if (_currentPath == null) return null;
    final soloud = _soloud;
    final handle = _handle;
    var elapsed = Duration.zero;
    if (soloud != null && handle != null) {
      try {
        if (soloud.getIsValidVoiceHandle(handle)) elapsed = soloud.getPosition(handle);
      } on Object catch (err, stack) {
        _log.warning('Failed to read the playback position', err, stack);
      }
    }
    return (elapsed: elapsed, total: _length);
  }

  void _onFinished(int generation) {
    if (generation != _generation || _currentPath == null) return;
    _log.fine('Playback finished; reverting to the stopped state');
    _clear();
    unawaited(_release());
  }

  /// Forgets the active track and stops the position ticker.
  void _clear() {
    _currentPath = null;
    _ticker?.cancel();
    _ticker = null;
    _progress.value = null;
    notifyListeners();
  }

  /// Stops the active voice and frees its source.
  Future<void> _release() async {
    final soloud = _soloud;
    final source = _source;
    unawaited(_finished?.cancel());
    _finished = null;
    _source = null;
    _handle = null;
    _length = null;
    if (soloud == null || source == null) return;
    try {
      await soloud.disposeSource(source);
    } on Object catch (err, stack) {
      _log.warning('Failed to release the audio source', err, stack);
    }
  }

  void _startTicker() {
    _progress.value = (elapsed: Duration.zero, total: null);
    _ticker ??= Timer.periodic(playbackTick, (_) => _progress.value = _readPosition());
  }

  @override
  void dispose() {
    _ticker?.cancel();
    unawaited(_finished?.cancel());
    // Frees every source and closes the output device.
    _soloud?.deinit();
    _progress.dispose();
    super.dispose();
  }
}
