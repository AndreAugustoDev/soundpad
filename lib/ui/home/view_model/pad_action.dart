/// What the user asks of a pad, collected by the widgets and applied after rendering.
library;

/// User intent collected while rendering a pad, applied by `HomeScreen`.
sealed class PadAction {
  const PadAction();
}

/// Play the file at [path].
final class PlayAction extends PadAction {
  /// Creates the action playing [path].
  const PlayAction(this.path);

  /// Audio file to play.
  final String path;
}

/// Stop playback.
final class StopAction extends PadAction {
  /// Creates the action stopping playback.
  const StopAction();
}

/// Ask for confirmation, then delete the file at [path].
final class AskDeleteAction extends PadAction {
  /// Creates the action asking to delete [path].
  const AskDeleteAction(this.path);

  /// Audio file to delete.
  final String path;
}

/// Ask for a new name, then rename the sound at [path] and its covers.
final class AskRenameAction extends PadAction {
  /// Creates the action asking to rename [path].
  const AskRenameAction(this.path);

  /// Audio file to rename.
  final String path;
}

/// Ask for an image, by web address or file, and make it the cover of the sound at [path].
final class AskCoverAction extends PadAction {
  /// Creates the action asking for a cover for [path].
  const AskCoverAction(this.path);

  /// Audio file whose cover changes.
  final String path;
}

/// Ask for a key combination, then bind it to the sound at [path] system-wide.
final class AskShortcutAction extends PadAction {
  /// Creates the action asking for a shortcut for [path].
  const AskShortcutAction(this.path);

  /// Audio file the shortcut plays.
  final String path;
}
