/// Audio engine: playback lifecycle, volume and mute of each player, position, the output device, and the monitor player that
/// repeats each sound on the default device while another device is chosen. Players run on libmpv (`media_kit`)
/// behind [OutputPlayer], so tests can stand in for them.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:logging/logging.dart';
import 'package:media_kit/media_kit.dart';

final Logger _log = Logger('audio');

/// How often listeners hear about the playback position while a track plays (~20 Hz).
const Duration playbackTick = Duration(milliseconds: 50);

/// How long [AudioEngine.start] waits for the player to list the output devices before it gives up on the saved
/// one.
const Duration deviceListTimeout = Duration(seconds: 2);

/// Elapsed time and, when the decoder knows it, total length of the active track.
typedef PlaybackPosition = ({Duration elapsed, Duration? total});

/// Volume of one player in `0.0..1.0` and whether it is muted.
typedef VolumeLevels = ({double volume, bool muted});

/// An output device: the backend's [id] (`wasapi/{..}` for mpv, with its driver before the slash) and the
/// system's [name] for it, which is what the user sees and what is saved.
typedef OutputDevice = ({String id, String name});

/// The output device could not be listed or switched, with the backend's [detail].
final class AudioDeviceException implements Exception {
  /// Creates the exception described by [detail].
  const AudioDeviceException(this.detail);

  /// The cause, from the audio backend.
  final String detail;

  @override
  String toString() => 'AudioDeviceException($detail)';
}

/// One player on one output device: the part of the audio backend that [AudioEngine] uses.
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

/// [OutputPlayer] on a libmpv `Player`, tuned for short local sounds: no video and no cache.
final class MpvPlayer implements OutputPlayer {
  MpvPlayer._(this._player);

  /// Log prefixes of the mpv errors that mean the file cannot play: `cplayer` for an unknown format, `file` and
  /// `stream` for a file that cannot be opened. Other errors, such as a damaged frame, leave playback running.
  static const Set<String> fatalLogPrefixes = {'cplayer', 'file', 'stream'};

  /// Loads libmpv, once per process; throws when it is missing.
  static void ensureInitialized() => MediaKit.ensureInitialized();

  /// Creates a player; call [ensureInitialized] first.
  static Future<MpvPlayer> create() async {
    final player = Player(configuration: const PlayerConfiguration(title: 'Soundpad', pitch: false));
    if (player.platform case final NativePlayer native) {
      for (final MapEntry(:key, :value) in const {
        'vid': 'no',
        'cache': 'no',
        'cache-on-disk': 'no',
        'audio-client-name': 'Soundpad',
      }.entries) {
        await native.setProperty(key, value);
      }
    }
    return MpvPlayer._(player);
  }

  final Player _player;

  static List<OutputDevice> _convert(List<AudioDevice> devices) => [
    for (final device in devices)
      if (device.name != AudioDevice.auto().name)
        (id: device.name, name: device.description.isEmpty ? device.name : device.description),
  ];

  @override
  List<OutputDevice> get devices => _convert(_player.state.audioDevices);

  @override
  Stream<List<OutputDevice>> get deviceChanges => _player.stream.audioDevices.map(_convert);

  @override
  Duration get position => _player.state.position;

  @override
  Duration? get duration {
    final duration = _player.state.duration;
    return duration > Duration.zero ? duration : null;
  }

  @override
  Stream<void> get finished => _player.stream.completed.where((completed) => completed);

  @override
  Stream<String> get failures => _player.stream.log
      .where((log) => log.level == 'error' && fatalLogPrefixes.contains(log.prefix))
      .map((log) => log.text.trim());

  @override
  Future<void> open(String path) => _player.open(Media(path));

  @override
  Future<void> stop() => _player.stop();

  // mpv's volume is a percentage.
  @override
  Future<void> setVolume(double volume) => _player.setVolume(volume * 100);

  @override
  Future<void> setDevice(String? id) => _player.setAudioDevice(id == null ? AudioDevice.auto() : AudioDevice(id, ''));

  @override
  Future<void> dispose() => _player.dispose();
}

/// Owns the audio output and the active track: one track plays at a time.
///
/// Notifies listeners when a track starts or stops and when the output device or [monitoring] change. Volume and
/// mute are published separately through [levels] and [monitorLevels], and the playback position through
/// [progress], every [playbackTick] while a track plays, so the widgets that show them rebuild alone.
///
/// Two players do the work: the output plays on the chosen device and, while one is chosen and [monitoring] is on,
/// the monitor plays the same sound on the system default, so the user hears what goes into, say, a virtual
/// cable. Each has its own volume and mute: the output's (the remote one, heard by whoever listens to the chosen
/// device) and the monitor's (the local one, heard by the user).
class AudioEngine extends ChangeNotifier {
  /// Creates an engine on [output] and [monitor], which it owns and disposes. [start] builds them on libmpv; tests
  /// pass stand-ins.
  @visibleForTesting
  AudioEngine.withPlayers(this._output, this._monitor, {double initialVolume = 0.8, this._monitoring = true})
    : _levels = ValueNotifier((volume: initialVolume.clamp(0.0, 1.0), muted: false)),
      _monitorLevels = ValueNotifier((volume: initialVolume.clamp(0.0, 1.0), muted: false)) {
    final output = _output;
    if (output == null) return;
    _subscriptions.addAll([
      output.finished.listen((_) => _onFinished()),
      output.failures.listen((error) {
        _log.warning('The output cannot play $_currentPath: $error');
        _onFinished();
      }),
      if (_monitor case final monitor?)
        monitor.failures.listen((error) => _log.warning('The monitor cannot play $_currentPath: $error')),
    ]);
    _applyVolume(output, levels.value);
    if (_monitor case final monitor?) _applyVolume(monitor, monitorLevels.value);
  }

  /// Creates an engine without audio output: nothing plays, everything else works. For tests and previews.
  AudioEngine.disabled({double initialVolume = 0.8, bool monitoring = true})
    : this.withPlayers(null, null, initialVolume: initialVolume, monitoring: monitoring);

  /// Starts the audio output and creates the engine with a normalized [initialVolume] in `0.0..1.0`.
  ///
  /// Plays through the device named [outputDevice], or the system default when it is `null` or not connected, and
  /// also on the default device when [monitoring]. When libmpv cannot load or start, the failure is logged and the
  /// engine is disabled, as [AudioEngine.disabled].
  static Future<AudioEngine> start({double initialVolume = 0.8, String? outputDevice, bool monitoring = true}) async {
    final MpvPlayer output;
    final MpvPlayer monitor;
    try {
      MpvPlayer.ensureInitialized();
      output = await MpvPlayer.create();
      monitor = await MpvPlayer.create();
    } on Object catch (err, stack) {
      _log.severe('Failed to start the audio output; playback is disabled', err, stack);
      return AudioEngine.disabled(initialVolume: initialVolume, monitoring: monitoring);
    }
    final engine = AudioEngine.withPlayers(output, monitor, initialVolume: initialVolume, monitoring: monitoring);
    if (outputDevice != null) {
      try {
        await engine._waitForDevices();
        await engine.setOutputDevice(outputDevice);
      } on AudioDeviceException catch (err) {
        _log.warning('Output device "$outputDevice" is not available (${err.detail}); using the system default');
      }
    }
    return engine;
  }

  final OutputPlayer? _output;
  final OutputPlayer? _monitor;
  final List<StreamSubscription<Object?>> _subscriptions = [];
  final ValueNotifier<VolumeLevels> _levels;
  final ValueNotifier<VolumeLevels> _monitorLevels;

  /// Name of the device the engine plays through; `null` for the system default.
  String? _outputDevice;

  bool _monitoring;
  Timer? _ticker;
  String? _currentPath;

  /// Path of the track currently playing, if any.
  String? get currentPath => _currentPath;

  /// Whether a track is playing.
  bool get isPlaying => _currentPath != null;

  /// Volume and mute of the output player, notified on their own so that only the controls showing them rebuild.
  ValueListenable<VolumeLevels> get levels => _levels;

  /// Volume and mute of the monitor player, which repeats the sound on the system default while [monitorActive].
  ValueListenable<VolumeLevels> get monitorLevels => _monitorLevels;

  /// Output volume in `0.0..1.0`, kept while muted.
  double get volume => _levels.value.volume;

  /// Whether the output is muted; unmuting restores [volume].
  bool get isMuted => _levels.value.muted;

  /// Monitor volume in `0.0..1.0`, kept while muted.
  double get monitorVolume => _monitorLevels.value.volume;

  /// Whether the monitor is muted; unmuting restores [monitorVolume].
  bool get isMonitorMuted => _monitorLevels.value.muted;

  /// Name of the output device in use, or `null` while following the system default.
  String? get outputDevice => _outputDevice;

  /// Whether sounds also play on the system's default device while another output device is chosen.
  bool get monitoring => _monitoring;

  /// Whether sounds are repeated on the default device: [monitoring] is on and another output device is chosen.
  /// Only then does the monitor's volume matter.
  bool get monitorActive => _monitoring && _outputDevice != null;

  /// Turns [monitoring] on or off. Turning it off silences the default device at once; turning it on takes effect
  /// from the next sound.
  void setMonitoring(bool monitoring) {
    if (monitoring == _monitoring) return;
    _monitoring = monitoring;
    if (!monitorActive) _stopMonitor();
    notifyListeners();
  }

  /// Names of the connected output devices; empty without audio output.
  ///
  /// The backend may list a device once per audio driver (mpv on Linux: PipeWire, PulseAudio, ALSA...): only the
  /// devices of the driver it lists first, the one it uses, are kept.
  List<String> outputDevices() => [for (final device in _devices()) device.name];

  List<OutputDevice> _devices() {
    final devices = _output?.devices ?? const [];
    if (devices.isEmpty) return devices;
    final driver = _driverOf(devices.first);
    return [
      for (final device in devices)
        if (_driverOf(device) == driver) device,
    ];
  }

  static String _driverOf(OutputDevice device) => device.id.split('/').first;

  /// Waits until the output player has listed the devices, which it does shortly after it starts.
  Future<void> _waitForDevices() async {
    final output = _output;
    if (output == null || _devices().isNotEmpty) return;
    try {
      await output.deviceChanges.firstWhere((devices) => devices.isNotEmpty).timeout(deviceListTimeout);
    } on TimeoutException {
      _log.warning('No output devices were listed within $deviceListTimeout');
    }
  }

  /// Plays through the device called [name] from now on, or the system default when it is `null`. The playing
  /// track carries on.
  ///
  /// Throws an [AudioDeviceException] when there is no audio output, the device is gone or it fails to switch.
  Future<void> setOutputDevice(String? name) async {
    final output = _output;
    if (output == null) throw const AudioDeviceException('no audio output');
    String? id;
    if (name != null) {
      final match = _devices().where((device) => device.name == name).firstOrNull;
      if (match == null) throw AudioDeviceException('"$name" is not connected');
      id = match.id;
    }
    try {
      await output.setDevice(id);
    } on Object catch (err, stack) {
      _log.severe('Failed to switch the output to ${name ?? 'the system default'}', err, stack);
      throw AudioDeviceException('$err');
    }
    _outputDevice = name;
    if (!monitorActive) _stopMonitor();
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
    final monitor = _monitor;
    try {
      // Each player runs its calls in order, so a later stop() still wins over this open().
      await Future.wait([output.open(path), if (monitor != null) monitorActive ? monitor.open(path) : monitor.stop()]);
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

  /// Sets the output volume, clamped to `0.0..1.0`.
  void setVolume(double volume) => _setLevels(_output, _levels, (volume: volume.clamp(0.0, 1.0), muted: isMuted));

  /// Mutes or unmutes the output without losing its volume.
  void setMuted(bool muted) => _setLevels(_output, _levels, (volume: volume, muted: muted));

  /// Sets the monitor volume, clamped to `0.0..1.0`.
  void setMonitorVolume(double volume) =>
      _setLevels(_monitor, _monitorLevels, (volume: volume.clamp(0.0, 1.0), muted: isMonitorMuted));

  /// Mutes or unmutes the monitor without losing its volume.
  void setMonitorMuted(bool muted) => _setLevels(_monitor, _monitorLevels, (volume: monitorVolume, muted: muted));

  void _setLevels(OutputPlayer? player, ValueNotifier<VolumeLevels> notifier, VolumeLevels levels) {
    notifier.value = levels;
    if (player != null) _applyVolume(player, levels);
  }

  void _applyVolume(OutputPlayer player, VolumeLevels levels) {
    unawaited(
      player.setVolume(levels.muted ? 0.0 : levels.volume).catchError((Object err, StackTrace stack) {
        _log.warning('Failed to set the volume', err, stack);
      }),
    );
  }

  /// Reads the position of the output player.
  PlaybackPosition? _readPosition() {
    final output = _output;
    if (_currentPath == null || output == null) return null;
    return (elapsed: output.position, total: output.duration);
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

  Future<void> _stopPlayer(OutputPlayer player) async {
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
    _levels.dispose();
    _monitorLevels.dispose();
    super.dispose();
  }
}
