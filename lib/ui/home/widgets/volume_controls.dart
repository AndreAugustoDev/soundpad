/// The volume and mute controls of the output and of the monitor.
library;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/repositories/playback/audio_engine.dart';
import '../../core/localization/i18n.dart';
import '../../core/themes/theme.dart';

/// Width the top bar needs for [VolumeControls] at full size next to a usable search box; below it, pass
/// `compact: true`.
const double volumeControlsFullWidth = 600;

/// Volume controls of the top bar: a mute toggle, a slider and the percentage for each player that can be heard.
///
/// Shows one control for the output while it plays alone, and two side by side while the monitor repeats the sound
/// on the system default ([AudioEngine.monitorActive]): the output's (remote, the chosen device) and the monitor's
/// (local, what the user hears). When [compact], the sliders are shorter and the percentage shows only while
/// dragging. Listens to [AudioEngine.levels] and [AudioEngine.monitorLevels] itself, so dragging a slider rebuilds
/// its control and nothing else.
class VolumeControls extends StatelessWidget {
  /// Creates the controls of [audio], shortened when [compact].
  const VolumeControls({super.key, required this.audio, this.compact = false});

  /// Engine whose volumes are shown and changed.
  final AudioEngine audio;

  /// Whether the top bar is narrow, so both controls fit next to the search box.
  final bool compact;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: audio,
    builder: (context, _) {
      final t = context.t.topBar;
      final device = audio.outputDevice;
      if (device == null || !audio.monitorActive) {
        return _VolumeControl(
          levels: audio.levels,
          onVolume: audio.setVolume,
          onMuted: audio.setMuted,
          icon: Icons.volume_up_outlined,
          muteTooltip: t.mute,
          unmuteTooltip: t.unmute,
        );
      }
      return Row(
        mainAxisSize: MainAxisSize.min,
        spacing: compact ? 0 : 12,
        children: [
          _VolumeControl(
            levels: audio.levels,
            onVolume: audio.setVolume,
            onMuted: audio.setMuted,
            icon: Icons.cable,
            mutedIcon: Icons.volume_off_outlined,
            muteTooltip: t.muteOutput(device: device),
            unmuteTooltip: t.unmuteOutput(device: device),
            label: t.outputVolume(device: device),
            compact: compact,
          ),
          _VolumeControl(
            levels: audio.monitorLevels,
            onVolume: audio.setMonitorVolume,
            onMuted: audio.setMonitorMuted,
            icon: Icons.headphones_outlined,
            mutedIcon: Icons.headset_off_outlined,
            muteTooltip: t.muteMonitor,
            unmuteTooltip: t.unmuteMonitor,
            label: t.monitorVolume,
            compact: compact,
          ),
        ],
      );
    },
  );
}

/// Mute toggle, slider and percentage of one player's [levels].
class _VolumeControl extends StatelessWidget {
  const _VolumeControl({
    required this.levels,
    required this.onVolume,
    required this.onMuted,
    required this.icon,
    this.mutedIcon = Icons.volume_off_outlined,
    required this.muteTooltip,
    required this.unmuteTooltip,
    this.label,
    this.compact = false,
  });

  final ValueListenable<VolumeLevels> levels;
  final ValueChanged<double> onVolume;
  final ValueChanged<bool> onMuted;

  /// Icon of the toggle while sound is on.
  final IconData icon;

  /// Icon of the toggle while muted or at zero.
  final IconData mutedIcon;
  final String muteTooltip;
  final String unmuteTooltip;

  /// Semantic label of the slider, telling the controls apart.
  final String? label;

  /// Whether to shorten the slider and show the percentage only while dragging.
  final bool compact;

  @override
  Widget build(BuildContext context) =>
      ValueListenableBuilder(valueListenable: levels, builder: (context, levels, _) => _build(context, levels));

  Widget _build(BuildContext context, VolumeLevels levels) {
    final palette = Palette.of(context);
    final (:volume, :muted) = levels;
    final percent = '${(volume * 100).round()}%';

    Widget slider = Slider(
      value: volume,
      onChanged: muted ? null : onVolume,
      label: compact ? percent : null,
      showValueIndicator: compact ? ShowValueIndicator.onDrag : ShowValueIndicator.never,
    );
    if (label case final label?) slider = Semantics(label: label, child: slider);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          onPressed: () => onMuted(!muted),
          tooltip: muted ? unmuteTooltip : muteTooltip,
          iconSize: 20,
          icon: Icon(muted || volume == 0 ? mutedIcon : icon),
        ),
        SizedBox(width: compact ? 56 : 90, child: slider),
        if (!compact)
          SizedBox(
            width: 40,
            child: Text(
              percent,
              textAlign: TextAlign.right,
              style: TextStyle(fontSize: 11, color: palette.textMuted),
            ),
          ),
      ],
    );
  }
}
