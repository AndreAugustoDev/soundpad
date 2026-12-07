/// The message shown where pads would be when there are none.
library;

import 'package:material_ui/material_ui.dart';

import '../../core/themes/theme.dart';

/// Centered message shown instead of the grid.
class EmptyState extends StatelessWidget {
  /// Creates a message with a [title], a [body] and optional [details] lines below it.
  const EmptyState({super.key, this.icon, required this.title, required this.body, this.details = const []});

  /// Large icon above the title.
  final IconData? icon;

  /// Heading of the message.
  final String title;

  /// Explanation under the heading.
  final String body;

  /// Extra lines under the body.
  final List<Widget> details;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 40),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 44, color: palette.textMuted), const SizedBox(height: 8)],
          Text(
            title,
            textAlign: TextAlign.center,
            style: semibold(20, color: palette.text),
          ),
          const SizedBox(height: 6),
          Text(
            body,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: palette.text),
          ),
          for (final detail in details) ...[const SizedBox(height: 6), detail],
        ],
      ),
    );
  }
}
