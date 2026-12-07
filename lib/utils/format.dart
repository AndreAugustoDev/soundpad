/// Formatting of playback times and progress.
library;

/// Formats a duration as `m:ss`.
String formatDuration(Duration duration) {
  final seconds = duration.inSeconds;
  return '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
}

/// Formats a playback position as `m:ss / m:ss`, or `m:ss` when the length is unknown.
String formatPosition(Duration elapsed, Duration? total) =>
    total == null ? formatDuration(elapsed) : '${formatDuration(elapsed)} / ${formatDuration(total)}';

/// Fraction of the track already played, if its length is known.
double? progressFraction(Duration elapsed, Duration? total) {
  if (total == null || total == Duration.zero) return null;
  return (elapsed.inMicroseconds / total.inMicroseconds).clamp(0.0, 1.0);
}
