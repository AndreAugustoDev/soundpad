/// A one-line title that scrolls while it is active and does not fit.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

/// Marquee scroll speed in logical pixels per second.
const double tickerSpeed = 35;

/// Text between two copies of a scrolling title.
const String _marqueeGap = '      •      ';

/// A one-line title: truncated with `…` at rest, scrolling while [active] when it does not fit [width].
///
/// The ticker runs only while the title scrolls, so idle pads cost no frames.
class Marquee extends StatefulWidget {
  /// Creates a title showing [text] in [style] within [width] logical pixels.
  const Marquee({super.key, required this.text, required this.style, required this.width, required this.active});

  /// Text to show.
  final String text;

  /// Style of the text.
  final TextStyle style;

  /// Width available to the text.
  final double width;

  /// Whether the text may scroll (pad hovered or playing).
  final bool active;

  @override
  State<Marquee> createState() => _MarqueeState();
}

class _MarqueeState extends State<Marquee> with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker((elapsed) => _offset.value = elapsed);
  final ValueNotifier<Duration> _offset = ValueNotifier(Duration.zero);
  TextPainter? _loop;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(Marquee oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The pad rebuilds the title on every frame of its hover fade: measure only when the result can change.
    if (oldWidget.text != widget.text ||
        oldWidget.style != widget.style ||
        oldWidget.width != widget.width ||
        oldWidget.active != widget.active) {
      _sync();
    }
  }

  /// Measures the text and starts or stops scrolling.
  void _sync() {
    final scaler = MediaQuery.textScalerOf(context);
    final full = TextPainter(
      text: TextSpan(text: widget.text, style: widget.style),
      textDirection: TextDirection.ltr,
      maxLines: 1,
      textScaler: scaler,
    )..layout();
    final scrolls = widget.active && full.width > widget.width;
    full.dispose();

    if (scrolls) {
      _loop?.dispose();
      _loop = TextPainter(
        text: TextSpan(text: '${widget.text}$_marqueeGap', style: widget.style),
        textDirection: TextDirection.ltr,
        maxLines: 1,
        textScaler: scaler,
      )..layout();
      if (!_ticker.isActive) _ticker.start();
    } else {
      if (_ticker.isActive) _ticker.stop();
      _offset.value = Duration.zero;
      _loop?.dispose();
      _loop = null;
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _offset.dispose();
    _loop?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loop = _loop;
    if (loop == null) {
      return Text(widget.text, style: widget.style, maxLines: 1, softWrap: false, overflow: TextOverflow.ellipsis);
    }
    return SizedBox(
      width: widget.width,
      height: loop.height,
      child: ClipRect(child: CustomPaint(painter: _MarqueePainter(loop, _offset))),
    );
  }
}

class _MarqueePainter extends CustomPainter {
  _MarqueePainter(this.loop, this.elapsed) : super(repaint: elapsed);

  final TextPainter loop;
  final ValueListenable<Duration> elapsed;

  @override
  void paint(Canvas canvas, Size size) {
    final itemWidth = loop.width;
    if (itemWidth <= 0) return;
    final seconds = elapsed.value.inMicroseconds / Duration.microsecondsPerSecond;
    var x = -((seconds * tickerSpeed) % itemWidth);
    while (x < size.width) {
      loop.paint(canvas, Offset(x, 0));
      x += itemWidth;
    }
  }

  @override
  bool shouldRepaint(_MarqueePainter old) => old.loop != loop;
}
