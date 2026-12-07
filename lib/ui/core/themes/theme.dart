/// Visual theme: color palettes, corner radii, text styles and the [ThemeData] of the light and dark themes.
///
/// Widgets read colors from [Palette.of] instead of hardcoding them. A new color goes into [Palette] with a
/// value for both [Palette.dark] and [Palette.light].
library;

import 'dart:ui' show lerpDouble;

import 'package:google_fonts/google_fonts_lite.dart';
import 'package:material_ui/material_ui.dart';

/// Corner radius of buttons, inputs and menu items.
const double radius = 8;

/// Corner radius of cards, pads, popups and dialogs.
const double radiusCard = 12;

/// The Google Fonts family of every text: Inter Regular, with Inter SemiBold at [FontWeight.w600].
const String fontName = 'Inter';

/// The weights that have an Inter file in `pubspec.yaml`. Text in any other weight would be simulated by the
/// engine (or, through google_fonts, fail to load), so styles only use these.
const List<FontWeight> shippedWeights = [FontWeight.w400, FontWeight.w600];

/// The family google_fonts registers Inter in [weight] under: each weight is a family of its own (`Inter_regular`,
/// `Inter_600`), so a style must take the family of its weight rather than only change the weight.
String familyOf(FontWeight weight) => GoogleFontsLite.getFont(fontName, fontWeight: weight).fontFamily ?? fontName;

/// The family of Inter Regular, for text that does not take its style from the theme.
final String fontFamily = familyOf(FontWeight.w400);

/// Loads the bundled Inter files before the first frame, so that no text is first drawn in a fallback font.
///
/// Fetching from the network is off: a weight without a bundled file fails instead of being downloaded.
Future<void> loadFonts() async {
  GoogleFontsLite.config.allowRuntimeFetching = false;
  for (final weight in shippedWeights) {
    familyOf(weight);
  }
  await GoogleFontsLite.pendingFonts();
}

/// A [TextStyle] in Inter SemiBold, for titles and emphasis.
TextStyle semibold(double size, {Color? color}) =>
    GoogleFontsLite.getFont(fontName, fontSize: size, fontWeight: FontWeight.w600, color: color);

/// [style] with an explicit, shipped weight. Its own weight, or else [geometry]'s, is kept when shipped; otherwise
/// Medium (the weight Material gives labels and small titles) and heavier become SemiBold, lighter ones Regular.
TextStyle? _withShippedWeight(TextStyle? style, TextStyle? geometry) {
  final weight = style?.fontWeight ?? geometry?.fontWeight ?? FontWeight.w400;
  if (shippedWeights.contains(weight)) return style?.copyWith(fontWeight: weight);
  return style?.copyWith(fontWeight: weight.value >= FontWeight.w500.value ? FontWeight.w600 : FontWeight.w400);
}

/// [theme] with every style in a [shippedWeights] weight.
///
/// In Material 3 the weights live in the typography's geometry, which [Theme.of] merges under the text theme, so
/// they are read from [geometry] and written into [theme] explicitly.
TextTheme _withShippedWeights(TextTheme theme, TextTheme geometry) => theme.copyWith(
  displayLarge: _withShippedWeight(theme.displayLarge, geometry.displayLarge),
  displayMedium: _withShippedWeight(theme.displayMedium, geometry.displayMedium),
  displaySmall: _withShippedWeight(theme.displaySmall, geometry.displaySmall),
  headlineLarge: _withShippedWeight(theme.headlineLarge, geometry.headlineLarge),
  headlineMedium: _withShippedWeight(theme.headlineMedium, geometry.headlineMedium),
  headlineSmall: _withShippedWeight(theme.headlineSmall, geometry.headlineSmall),
  titleLarge: _withShippedWeight(theme.titleLarge, geometry.titleLarge),
  titleMedium: _withShippedWeight(theme.titleMedium, geometry.titleMedium),
  titleSmall: _withShippedWeight(theme.titleSmall, geometry.titleSmall),
  bodyLarge: _withShippedWeight(theme.bodyLarge, geometry.bodyLarge),
  bodyMedium: _withShippedWeight(theme.bodyMedium, geometry.bodyMedium),
  bodySmall: _withShippedWeight(theme.bodySmall, geometry.bodySmall),
  labelLarge: _withShippedWeight(theme.labelLarge, geometry.labelLarge),
  labelMedium: _withShippedWeight(theme.labelMedium, geometry.labelMedium),
  labelSmall: _withShippedWeight(theme.labelSmall, geometry.labelSmall),
);

/// Colors of one theme.
@immutable
class Palette extends ThemeExtension<Palette> {
  /// Creates a palette from its colors.
  const Palette({
    required this.background,
    required this.panel,
    required this.surface,
    required this.surfaceHover,
    required this.border,
    required this.text,
    required this.textMuted,
    required this.accent,
    required this.onAccent,
    required this.danger,
    required this.warning,
    required this.shadowAlpha,
  });

  /// Graphite dark theme with a green accent.
  static const Palette dark = Palette(
    background: Color(0xFF141518),
    panel: Color(0xFF1A1C20),
    surface: Color(0xFF24272C),
    surfaceHover: Color(0xFF2E3138),
    border: Color(0xFF2C2F35),
    text: Color(0xFFE8E8EA),
    textMuted: Color(0xFF8F929A),
    accent: Color(0xFF3ECF8E),
    onAccent: Color(0xFF0B2E1F),
    danger: Color(0xFFE55C5C),
    warning: Color(0xFFE8A83C),
    shadowAlpha: 110 / 255,
  );

  /// Light theme with the same green accent, darkened for contrast on white.
  static const Palette light = Palette(
    background: Color(0xFFF4F5F7),
    panel: Color(0xFFFFFFFF),
    surface: Color(0xFFECEEF1),
    surfaceHover: Color(0xFFE1E4E8),
    border: Color(0xFFDCDFE4),
    text: Color(0xFF1C1D21),
    textMuted: Color(0xFF6B6F78),
    accent: Color(0xFF1F9E6A),
    onAccent: Color(0xFFFFFFFF),
    danger: Color(0xFFC93C3C),
    warning: Color(0xFFB77912),
    shadowAlpha: 40 / 255,
  );

  /// Central area behind the pad grid.
  final Color background;

  /// Sidebar and bottom bars, popups and dialogs.
  final Color panel;

  /// Inputs and widgets at rest.
  final Color surface;

  /// Widgets under the pointer.
  final Color surfaceHover;

  /// Hairlines and separators.
  final Color border;

  /// Body text.
  final Color text;

  /// Secondary text: hints, counts, captions.
  final Color textMuted;

  /// Highlight for the playing pad, progress, selection and primary actions.
  final Color accent;

  /// Text and icons drawn on top of [accent].
  final Color onAccent;

  /// Destructive actions and errors.
  final Color danger;

  /// Warnings.
  final Color warning;

  /// Opacity of the shadow under popups and dialogs.
  final double shadowAlpha;

  /// The palette of the theme shown at [context].
  static Palette of(BuildContext context) =>
      Theme.of(context).extension<Palette>() ?? (Theme.of(context).brightness == Brightness.dark ? dark : light);

  @override
  Palette copyWith({
    Color? background,
    Color? panel,
    Color? surface,
    Color? surfaceHover,
    Color? border,
    Color? text,
    Color? textMuted,
    Color? accent,
    Color? onAccent,
    Color? danger,
    Color? warning,
    double? shadowAlpha,
  }) => Palette(
    background: background ?? this.background,
    panel: panel ?? this.panel,
    surface: surface ?? this.surface,
    surfaceHover: surfaceHover ?? this.surfaceHover,
    border: border ?? this.border,
    text: text ?? this.text,
    textMuted: textMuted ?? this.textMuted,
    accent: accent ?? this.accent,
    onAccent: onAccent ?? this.onAccent,
    danger: danger ?? this.danger,
    warning: warning ?? this.warning,
    shadowAlpha: shadowAlpha ?? this.shadowAlpha,
  );

  @override
  Palette lerp(Palette? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t) ?? b;
    return Palette(
      background: mix(background, other.background),
      panel: mix(panel, other.panel),
      surface: mix(surface, other.surface),
      surfaceHover: mix(surfaceHover, other.surfaceHover),
      border: mix(border, other.border),
      text: mix(text, other.text),
      textMuted: mix(textMuted, other.textMuted),
      accent: mix(accent, other.accent),
      onAccent: mix(onAccent, other.onAccent),
      danger: mix(danger, other.danger),
      warning: mix(warning, other.warning),
      shadowAlpha: lerpDouble(shadowAlpha, other.shadowAlpha, t) ?? other.shadowAlpha,
    );
  }
}

/// Builds the [ThemeData] of one theme from its [Palette].
ThemeData buildTheme(Brightness brightness) {
  final p = brightness == Brightness.dark ? Palette.dark : Palette.light;
  final scheme = ColorScheme(
    brightness: brightness,
    primary: p.accent,
    onPrimary: p.onAccent,
    secondary: p.accent,
    onSecondary: p.onAccent,
    error: p.danger,
    onError: Colors.white,
    surface: p.panel,
    onSurface: p.text,
    onSurfaceVariant: p.textMuted,
    outline: p.border,
    outlineVariant: p.border,
    surfaceContainerHighest: p.surface,
  );
  const shapeSmall = RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(radius)));
  const shapeCard = RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(radiusCard)));

  final base = ThemeData(
    brightness: brightness,
    colorScheme: scheme,
    fontFamily: fontFamily,
    visualDensity: VisualDensity.compact,
    scaffoldBackgroundColor: p.background,
    canvasColor: p.panel,
    dividerColor: p.border,
    hoverColor: p.surfaceHover,
    splashFactory: NoSplash.splashFactory,
    extensions: [p],
  );
  return base.copyWith(
    // Each style takes the google_fonts family of its weight once the weight is a shipped one.
    textTheme: GoogleFontsLite.getTextTheme(
      fontName,
      _withShippedWeights(base.textTheme.apply(bodyColor: p.text, displayColor: p.text), base.typography.englishLike),
    ),
    dividerTheme: DividerThemeData(color: p.border, thickness: 1, space: 1),
    tooltipTheme: TooltipThemeData(
      waitDuration: const Duration(milliseconds: 500),
      textStyle: TextStyle(fontFamily: fontFamily, fontSize: 12, color: p.text),
      decoration: BoxDecoration(
        color: p.panel,
        border: Border.all(color: p.border),
        borderRadius: BorderRadius.circular(radius),
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: p.panel,
      surfaceTintColor: Colors.transparent,
      shape: shapeSmall.copyWith(side: BorderSide(color: p.border)),
      elevation: 6,
      shadowColor: Colors.black.withValues(alpha: p.shadowAlpha),
      // Material 3 menu items read labelTextStyle (textStyle is the Material 2 one); keep them in Regular.
      labelTextStyle: WidgetStatePropertyAll(TextStyle(fontFamily: fontFamily, fontSize: 14, color: p.text)),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: p.panel,
      surfaceTintColor: Colors.transparent,
      shape: shapeCard.copyWith(side: BorderSide(color: p.border)),
      elevation: 8,
      shadowColor: Colors.black.withValues(alpha: p.shadowAlpha),
      titleTextStyle: semibold(20, color: p.text),
      contentTextStyle: TextStyle(fontFamily: fontFamily, fontSize: 14, color: p.text),
    ),
    sliderTheme: SliderThemeData(
      trackHeight: 4,
      activeTrackColor: p.accent,
      inactiveTrackColor: p.border,
      thumbColor: p.accent,
      overlayShape: SliderComponentShape.noOverlay,
      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
      disabledActiveTrackColor: p.textMuted,
      disabledThumbColor: p.textMuted,
      disabledInactiveTrackColor: p.border,
      valueIndicatorColor: p.accent,
      valueIndicatorTextStyle: semibold(12, color: p.onAccent),
    ),
    textSelectionTheme: TextSelectionThemeData(cursorColor: p.accent, selectionColor: p.accent.withValues(alpha: 0.35)),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(foregroundColor: p.textMuted, shape: shapeSmall),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: p.text, shape: shapeSmall),
    ),
    filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(shape: shapeSmall)),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: p.text,
        side: BorderSide(color: p.border),
        shape: shapeSmall,
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(style: SegmentedButton.styleFrom(shape: shapeSmall)),
  );
}
