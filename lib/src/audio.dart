/// Audio engine on libmpv (`media_kit`): playback lifecycle, volume, mute, position, the output device, and the
/// monitor player that repeats each sound on the default device while another device is chosen.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:logging/logging.dart';
import 'package:media_kit/media_kit.dart';

final Logger _log = Logger('audio');

/// How often listeners hear about the playback position while a track plays (~20 Hz).
const Duration playbackTick = Duration(milliseconds: 50);

/// How long [AudioEngine.start] waits for mpv to list the output devices before it gives up on the saved one.
const Duration deviceListTimeout = Duration(seconds: 2);

/// Elapsed time and, when the decoder knows it, total length of the active track.
typedef PlaybackPosition = ({Duration elapsed, Duration? total});

/// The output device could not be listed or switched, with the backend's [detail].
final class AudioDeviceException implements Exception {
  /// Creates the exception described by [detail].
  const AudioDeviceException(this.detail);

  /// The cause, from the audio backend.
  final String detail;

  @override
  String toString() => 'AudioDeviceException($detail)';
}

/// Owns the audio output and the active track: one track plays at a time.
///
/// Notifies listeners when a track starts or stops and when volume, mute, the output device or [monitoring]
/// change. The playback position is published separately through [progress], every [playbackTick] while a track
/// plays, so only progress widgets rebuild at that rate.
///
/// Two mpv players do the work: the output plays on the chosen device and, while that is not the system default
/// and [monitoring] is on, the monitor plays the same sound on the default device, so the user hears what goes
/// into, say, a virtual cable.
class AudioEngine extends ChangeNotifier {
  AudioEngine._(this._output, this._monitor, double initialVolume, {this._monitoring = true})
    : _volume = initialVolume.clamp(0.0, 1.0) {
    final output = _output;
    if (output == null) return;
    _subscriptions.addAll([
      output.stream.completed.listen((completed) {
        if (completed) _onFinished();
      }),
      output.stream.error.listen((error) {
        _log.warning('The output failed to play $_currentPath: $error');
        _onFinished();
      }),
      if (_monitor case final monitor?)
        monitor.stream.error.listen((error) => _log.warning('The monitor failed to play $_currentPath: $error')),
    ]);
  }

  /// Creates an engine without audio output: nothing plays, everything else works. For tests and previews.
  AudioEngine.disabled({double initialVolume = 0.8, bool monitoring = true})
    : this._(null, null, initialVolume, monitoring: monitoring);

  /// Starts the audio output and creates the engine with a normalized [initialVolume] in `0.0..1.0`.
  ///
  /// Plays through the device named [outputDevice], or the system default when it is `null` or not connected, and
  /// also on the default device when [monitoring]. When libmpv cannot load or start, the failure is logged and the
  /// engine is disabled, as [AudioEngine.disabled].
  static Future<AudioEngine> start({double initialVolume = 0.8, String? outputDevice, bool monitoring = true}) async {
    final Player output;
    final Player monitor;
    try {
      MediaKit.ensureInitialized();
      output = await _createPlayer();
      monitor = await _createPlayer();
    } on Object catch (err, stack) {
      _log.severe('Failed to start the audio output; playback is disabled', err, stack);
      return AudioEngine.disabled(initialVolume: initialVolume, monitoring: monitoring);
    }
    final engine = AudioEngine._(output, monitor, initialVolume, monitoring: monitoring);
    if (outputDevice != null) {
      try {
        await engine._waitForDevices();
        await engine.setOutputDevice(outputDevice);
      } on AudioDeviceException catch (err) {
        _log.warning('Output device "$outputDevice" is not available (${err.detail}); using the system default');
      }
    }
    engine._applyVolume();
    return engine;
  }

  /// A player tuned for short local sounds: no video and no cache.
  static Future<Player> _createPlayer() async {
    final player = Player(configuration: const PlayerConfiguration(title: 'Soundpad', pitch: false));
    final native = player.platform;
    if (native is NativePlayer) {
      for (final MapEntry(:key, :value) in const {
        'vid': 'no',
        'cache': 'no',
        'cache-on-disk': 'no',
        'audio-client-name': 'Soundpad',
      }.entries) {
        await native.setProperty(key, value);
      }
    }
    return player;
  }

  final Player? _output;
  final Player? _monitor;
  final List<StreamSubscription<Object>> _subscriptions = [];

  /// Name of the device the engine plays through; `null` for the system default.
  String? _outputDevice;

  bool _monitoring;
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

  /// Name of the output device in use, or `null` while following the system default.
  String? get outputDevice => _outputDevice;

  /// Whether sounds also play on the system's default device while another output device is chosen.
  bool get monitoring => _monitoring;

  /// Whether the sound playing now is repeated on the default device: [monitoring] is on and another output
  /// device is chosen.
  bool get _monitorActive => _monitoring && _outputDevice != null;

  /// Turns [monitoring] on or off. Turning it off silences the default device at once; turning it on takes effect
  /// from the next sound.
  void setMonitoring(bool monitoring) {
    if (monitoring == _monitoring) return;
    _monitoring = monitoring;
    if (!_monitorActive) _stopMonitor();
    notifyListeners();
  }

  /// Names of the connected output devices, as mpv describes them; empty without audio output.
  ///
  /// mpv may list a device once per audio driver (on Linux, PipeWire, PulseAudio and ALSA): only the devices of the
  /// driver it lists first, the one it uses, are kept.
  List<String> outputDevices() {
    final devices = _devices();
    return [for (final device in devices) device.description.isEmpty ? device.name : device.description];
  }

  List<AudioDevice> _devices() {
    final output = _output;
    if (output == null) return const [];
    final devices = [
      for (final device in output.state.audioDevices)
        if (device.name != AudioDevice.auto().name) device,
    ];
    if (devices.isEmpty) return devices;
    final driver = _driverOf(devices.first);
    return [
      for (final device in devices)
        if (_driverOf(device) == driver) device,
    ];
  }

  static String _driverOf(AudioDevice device) => device.name.split('/').first;

  /// Waits until mpv has listed the output devices, which it does shortly after the player starts.
  Future<void> _waitForDevices() async {
    final output = _output;
    if (output == null || _devices().isNotEmpty) return;
    try {
      await output.stream.audioDevices
          .firstWhere((devices) => devices.any((d) => d.name != AudioDevice.auto().name))
          .timeout(deviceListTimeout);
    } on TimeoutException {
      _log.warning('mpv listed no output devices within $deviceListTimeout');
    }
  }

  /// Plays through the device called [name] from now on, or the system default when it is `null`. The playing
  /// track carries on.
  ///
  /// Throws an [AudioDeviceException] when there is no audio output, the device is gone or it fails to switch.
  Future<void> setOutputDevice(String? name) async {
    final output = _output;
    if (output == null) throw const AudioDeviceException('no audio output');
    var device = AudioDevice.auto();
    if (name != null) {
      final match = _devices().where((d) => d.description == name || d.name == name).firstOrNull;
      if (match == null) throw AudioDeviceException('"$name" is not connected');
      device = match;
    }
    try {
      await output.setAudioDevice(device);
    } on Object catch (err, stack) {
      _log.severe('Failed to switch the output to ${name ?? 'the system default'}', err, stack);
      throw AudioDeviceException('$err');
    }
    _outputDevice = name;
    if (!_monitorActive) _stopMonitor();
    _log.info('Playing through ${name ?? 'the system default'}');
    notifyListeners();
  }

  final ValueNotifier<PlaybackPosition?> _progress = ValueNotifier(null);

  /// Elapsed time and length of the active track, updated every [playbackTick]; `null` when nothing plays.
  ValueListenable<PlaybackPosition?> get progress => _progress;

  /// Plays the file at [path], replacing whatever is playing.
  Future<void> play(String path) async {
    final output = _output;
    if (output == null) {
      _log.warning('Audio output is not available');
      return;
    }
    _currentPath = path;
    _startTicker();
    notifyListeners();
    final media = Media(path);
    final monitor = _monitor;
    try {
      // Each player runs its calls in order, so a later stop() still wins over this open().
      await Future.wait([
        output.open(media),
        if (monitor != null) _monitorActive ? monitor.open(media) : monitor.stop(),
      ]);
      _log.info('Started playback of $path');
    } on Object catch (err, stack) {
      _log.severe('Failed to play $path', err, stack);
      if (_currentPath == path) await stop();
    }
  }

  /// Stops playback immediately.
  Future<void> stop() async {
    if (_currentPath == null) return;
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

  void _applyVolume() {
    notifyListeners();
    // mpv's volume is a percentage.
    final percent = _muted ? 0.0 : _volume * 100;
    for (final player in [?_output, ?_monitor]) {
      unawaited(
        player.setVolume(percent).catchError((Object err, StackTrace stack) {
          _log.warning('Failed to set the volume', err, stack);
        }),
      );
    }
  }

  /// Reads the position of the output player.
  PlaybackPosition? _readPosition() {
    final output = _output;
    if (_currentPath == null || output == null) return null;
    final total = output.state.duration;
    return (elapsed: output.state.position, total: total > Duration.zero ? total : null);
  }

  void _onFinished() {
    if (_currentPath == null) return;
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

  /// Stops both players, which closes the file.
  Future<void> _release() async {
    await Future.wait([
      for (final player in [?_output, ?_monitor]) _stopPlayer(player),
    ]);
  }

  void _stopMonitor() {
    if (_monitor case final monitor?) unawaited(_stopPlayer(monitor));
  }

  Future<void> _stopPlayer(Player player) async {
    try {
      await player.stop();
    } on Object catch (err, stack) {
      _log.warning('Failed to stop a player', err, stack);
    }
  }

  void _startTicker() {
    _progress.value = (elapsed: Duration.zero, total: null);
    _ticker ??= Timer.periodic(playbackTick, (_) => _progress.value = _readPosition());
  }

  @override
  void dispose() {
    _ticker?.cancel();
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    for (final player in [?_output, ?_monitor]) {
      unawaited(
        player.dispose().catchError((Object err, StackTrace stack) {
          _log.warning('Failed to close a player', err, stack);
        }),
      );
    }
    _progress.dispose();
    super.dispose();
  }
}
