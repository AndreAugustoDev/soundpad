/// [OutputPlayer] on libmpv (`media_kit`), tuned for short local sounds.
library;

import 'dart:async';

import 'package:media_kit/media_kit.dart';

import 'output_player.dart';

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
