import 'package:material_ui/material_ui.dart';

import '../widgets/duo_icon.dart';

// The design system in one file: every colour, type style, spacing and
// radius the app uses. Widgets read these through the theme (see
// `AppThemeContext` below), never as literals of their own.
//
// The look is EscapeBranch's, described in DESIGN.md: black, white and
// greys; one typeface; rounded corners; depth from soft fills and quiet
// borders rather than shadows or colour.

// ═════════════════════════════════════════════════════════════════════════════
// 1. COLORS
// ═════════════════════════════════════════════════════════════════════════════
/// The raw palette: black, white and a scale of greys. An input to the
/// theme; widgets read colours through `context.colorTokens` instead.
class AppColors {
  AppColors._();

  // ── Surface family ────────────────────────────────────────────────────────
  static const surface = Color(0xFFF9F9FA);
  static const surfaceDim = Color(0xFFDADADB);
  static const surfaceBright = Color(0xFFF9F9FA);
  static const surfaceContainerLowest = Color(0xFFFFFFFF);
  static const surfaceContainerLow = Color(0xFFF3F3F4);
  static const surfaceContainer = Color(0xFFEEEEEF);
  static const surfaceContainerHigh = Color(0xFFE8E8E9);
  static const surfaceContainerHighest = Color(0xFFE2E2E3);
  static const onSurface = Color(0xFF1A1C1D);
  static const onSurfaceVariant = Color(0xFF47464A);
  static const inverseSurface = Color(0xFF2F3132);
  static const inverseOnSurface = Color(0xFFF0F1F2);

  // ── Outline ───────────────────────────────────────────────────────────────
  static const outline = Color(0xFF78767B);
  static const outlineVariant = Color(0xFFC8C5CA);
  static const surfaceTint = Color(0xFF5F5E60);

  // ── Primary ───────────────────────────────────────────────────────────────
  static const primary = Color(0xFF000000);
  static const onPrimary = Color(0xFFFFFFFF);
  static const primaryContainer = Color(0xFF1C1B1D);
  static const onPrimaryContainer = Color(0xFF858386);
  static const inversePrimary = Color(0xFFC8C6C8);

  // ── Secondary ─────────────────────────────────────────────────────────────
  static const secondary = Color(0xFF5E5E67);
  static const onSecondary = Color(0xFFFFFFFF);
  static const secondaryContainer = Color(0xFFE0DEE9);
  static const onSecondaryContainer = Color(0xFF62626B);

  // ── Tertiary ──────────────────────────────────────────────────────────────
  static const tertiary = Color(0xFF000000);
  static const onTertiary = Color(0xFFFFFFFF);
  static const tertiaryContainer = Color(0xFF1F1A1A);
  static const onTertiaryContainer = Color(0xFF8A8282);

  // ── Error ─────────────────────────────────────────────────────────────────
  static const error = Color(0xFFBA1A1A);
  static const onError = Color(0xFFFFFFFF);
  static const errorContainer = Color(0xFFFFDAD6);
  static const onErrorContainer = Color(0xFF93000A);

  // ── Fixed tones ───────────────────────────────────────────────────────────
  static const primaryFixed = Color(0xFFE5E1E4);
  static const primaryFixedDim = Color(0xFFC8C6C8);
  static const onPrimaryFixed = Color(0xFF1C1B1D);
  static const onPrimaryFixedVariant = Color(0xFF474649);
  static const secondaryFixed = Color(0xFFE3E1EC);
  static const secondaryFixedDim = Color(0xFFC7C5D0);
  static const onSecondaryFixed = Color(0xFF1A1B23);
  static const onSecondaryFixedVariant = Color(0xFF46464F);
  static const tertiaryFixed = Color(0xFFEBE0DF);
  static const tertiaryFixedDim = Color(0xFFCEC4C4);
  static const onTertiaryFixed = Color(0xFF1F1A1A);
  static const onTertiaryFixedVariant = Color(0xFF4C4545);

  // ── Background ────────────────────────────────────────────────────────────
  static const background = Color(0xFFF9F9FA);
  static const onBackground = Color(0xFF1A1C1D);
  static const surfaceVariant = Color(0xFFE2E2E3);

  // ── Custom design tokens ──────────────────────────────────────────────────
  static const canvasWhite = Color(0xFFFFFFFF);
  static const surfaceSubtle = Color(0xFFFAFAFA);
  static const surfaceMuted = Color(0xFFF4F4F5);
  static const borderHairline = Color(0xFFE4E4E7);
  static const borderStrong = Color(0xFFD4D4D8);
  static const textMuted = Color(0xFF71717A);
  static const textSecondary = Color(0xFF52525B);

  // ── "Stark" primary used by the component spec ────────────────────────────
  static const starkPrimary = Color(0xFF09090B);
  static const starkPrimaryActive = Color(0xFF27272A);
}

// ═════════════════════════════════════════════════════════════════════════════
// 2. TYPOGRAPHY
// ═════════════════════════════════════════════════════════════════════════════
/// The text styles, all in Uncut Sans, which ships inside the app
/// (`assets/fonts/`, declared in `pubspec.yaml`): nothing is downloaded.
class AppTypography {
  AppTypography._();

  static const String family = 'UncutSans';

  /// The heaviest weight the font has.
  static const int heaviest = 700;

  static TextStyle _style({
    required double size,
    required double lineHeight,
    required int weight,
    required double letterSpacing,
  }) {
    return TextStyle(
      fontFamily: family,
      fontSize: size,
      height: lineHeight / size,
      letterSpacing: letterSpacing,
    ).weighted(weight);
  }

  // ── Display and headlines: tight and heavy ────────────────────────────────
  static final headlineXl = _style(
    size: 40,
    lineHeight: 44,
    weight: 700,
    letterSpacing: -1.6,
  );
  static final headlineXlMobile = _style(
    size: 30,
    lineHeight: 34,
    weight: 700,
    letterSpacing: -0.9,
  );
  static final headlineLg = _style(
    size: 28,
    lineHeight: 32,
    weight: 700,
    letterSpacing: -0.84,
  );
  static final headlineMd = _style(
    size: 22,
    lineHeight: 28,
    weight: 600,
    letterSpacing: -0.44,
  );
  static final headlineSm = _style(
    size: 18,
    lineHeight: 24,
    weight: 600,
    letterSpacing: -0.18,
  );

  // ── Body ──────────────────────────────────────────────────────────────────
  static final bodyLg = _style(
    size: 16,
    lineHeight: 24,
    weight: 400,
    letterSpacing: -0.16,
  );
  static final bodyMd = _style(
    size: 14,
    lineHeight: 20,
    weight: 400,
    letterSpacing: 0,
  );
  static final bodySm = _style(
    size: 12,
    lineHeight: 16,
    weight: 400,
    letterSpacing: 0,
  );

  // ── Labels: heavy and widely spaced (upper-cased where they are used) ─────
  static final labelLg = _style(
    size: 13,
    lineHeight: 18,
    weight: 600,
    letterSpacing: 0.4,
  );
  static final labelMd = _style(
    size: 11,
    lineHeight: 14,
    weight: 700,
    letterSpacing: 1.1,
  );
  static final labelSm = _style(
    size: 10,
    lineHeight: 12,
    weight: 700,
    letterSpacing: 1.0,
  );

  /// Material `TextTheme` mapping (semantic fallbacks to the design tokens).
  static TextTheme toTextTheme() {
    return TextTheme(
      displayLarge: headlineXl,
      displayMedium: headlineXl,
      displaySmall: headlineLg,
      headlineLarge: headlineLg,
      headlineMedium: headlineMd,
      headlineSmall: headlineSm,
      titleLarge: headlineSm,
      titleMedium: bodyLg.weighted(500),
      titleSmall: bodyMd.weighted(500),
      bodyLarge: bodyLg,
      bodyMedium: bodyMd,
      bodySmall: bodySm,
      labelLarge: labelLg,
      labelMedium: labelMd,
      labelSmall: labelSm,
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// 3. SPACING
// ═════════════════════════════════════════════════════════════════════════════
/// The spacing scale, and the paddings made from it that recur.
class AppSpacing {
  AppSpacing._();

  static const double gutter = 12.0;
  static const double gutterMobile = 8.0;
  static const double margin = 16.0;
  static const double marginMobile = 12.0;

  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 12.0;
  static const double lg = 16.0;
  static const double xl = 24.0;

  static const EdgeInsets allXs = EdgeInsets.all(xs);
  static const EdgeInsets allSm = EdgeInsets.all(sm);
  static const EdgeInsets allMd = EdgeInsets.all(md);
  static const EdgeInsets allLg = EdgeInsets.all(lg);
  static const EdgeInsets allXl = EdgeInsets.all(xl);

  static const EdgeInsets horizontalMd = EdgeInsets.symmetric(horizontal: md);
  static const EdgeInsets horizontalLg = EdgeInsets.symmetric(horizontal: lg);
  static const EdgeInsets page = EdgeInsets.symmetric(
    horizontal: margin,
    vertical: lg,
  );
}

// ═════════════════════════════════════════════════════════════════════════════
// 4. RADIUS
// ═════════════════════════════════════════════════════════════════════════════
/// Corner radii. Everything is rounded: the smaller the thing, the smaller
/// the radius, up to full pills for buttons and chips.
class AppRadius {
  AppRadius._();

  static const double xs = 6.0; // checkboxes, tiny markers
  static const double sm = 8.0; // badges, tooltips
  static const double base = 12.0; // grid tiles, small controls
  static const double md = 16.0; // inputs, pads, snackbars, menus
  static const double lg = 20.0; // groups of rows, the import button
  static const double xl = 24.0; // cards, dialogs, sheets
  static const double full = 9999.0;

  static const BorderRadius rXs = BorderRadius.all(Radius.circular(xs));
  static const BorderRadius rSm = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius rBase = BorderRadius.all(Radius.circular(base));
  static const BorderRadius rMd = BorderRadius.all(Radius.circular(md));
  static const BorderRadius rLg = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius rXl = BorderRadius.all(Radius.circular(xl));
  static const BorderRadius rFull = BorderRadius.all(Radius.circular(full));

  /// The shape of buttons and chips.
  static const OutlinedBorder pill = StadiumBorder();
}

// ═════════════════════════════════════════════════════════════════════════════
// 5. THEME EXTENSION — custom tokens not covered by ColorScheme
// ═════════════════════════════════════════════════════════════════════════════
/// The app's colour roles, carried by the theme so that light and dark are
/// one definition with two sets of values.
class AppColorTokens extends ThemeExtension<AppColorTokens> {
  final Color canvasWhite;
  final Color surfaceSubtle;
  final Color surfaceMuted;
  final Color borderHairline;
  final Color borderStrong;
  final Color textMuted;
  final Color textSecondary;
  final Color starkPrimary;
  final Color starkPrimaryActive;

  const AppColorTokens({
    required this.canvasWhite,
    required this.surfaceSubtle,
    required this.surfaceMuted,
    required this.borderHairline,
    required this.borderStrong,
    required this.textMuted,
    required this.textSecondary,
    required this.starkPrimary,
    required this.starkPrimaryActive,
  });

  static const light = AppColorTokens(
    canvasWhite: AppColors.canvasWhite,
    surfaceSubtle: AppColors.surfaceSubtle,
    surfaceMuted: AppColors.surfaceMuted,
    borderHairline: AppColors.borderHairline,
    borderStrong: AppColors.borderStrong,
    textMuted: AppColors.textMuted,
    textSecondary: AppColors.textSecondary,
    starkPrimary: AppColors.starkPrimary,
    starkPrimaryActive: AppColors.starkPrimaryActive,
  );

  /// The same roles with the greys turned over. Names describe the light
  /// theme: `canvasWhite` is the page colour, `starkPrimary` the ink.
  static const dark = AppColorTokens(
    canvasWhite: Color(0xFF09090B),
    surfaceSubtle: Color(0xFF0F0F11),
    surfaceMuted: Color(0xFF18181B),
    borderHairline: Color(0xFF27272A),
    borderStrong: Color(0xFF3F3F46),
    textMuted: Color(0xFFA1A1AA),
    textSecondary: Color(0xFFD4D4D8),
    starkPrimary: Color(0xFFFAFAFA),
    starkPrimaryActive: Color(0xFFD4D4D8),
  );

  /// What sits behind media shown edge to edge, and what is drawn on it.
  /// Black and white in both themes: a photo is not lit by the app's mode.
  static const mediaBackdrop = Color(0xFF000000);
  static const onMediaBackdrop = Color(0xFFFFFFFF);

  @override
  AppColorTokens copyWith({
    Color? canvasWhite,
    Color? surfaceSubtle,
    Color? surfaceMuted,
    Color? borderHairline,
    Color? borderStrong,
    Color? textMuted,
    Color? textSecondary,
    Color? starkPrimary,
    Color? starkPrimaryActive,
  }) {
    return AppColorTokens(
      canvasWhite: canvasWhite ?? this.canvasWhite,
      surfaceSubtle: surfaceSubtle ?? this.surfaceSubtle,
      surfaceMuted: surfaceMuted ?? this.surfaceMuted,
      borderHairline: borderHairline ?? this.borderHairline,
      borderStrong: borderStrong ?? this.borderStrong,
      textMuted: textMuted ?? this.textMuted,
      textSecondary: textSecondary ?? this.textSecondary,
      starkPrimary: starkPrimary ?? this.starkPrimary,
      starkPrimaryActive: starkPrimaryActive ?? this.starkPrimaryActive,
    );
  }

  @override
  AppColorTokens lerp(ThemeExtension<AppColorTokens>? other, double t) {
    if (other is! AppColorTokens) return this;
    return AppColorTokens(
      canvasWhite: Color.lerp(canvasWhite, other.canvasWhite, t)!,
      surfaceSubtle: Color.lerp(surfaceSubtle, other.surfaceSubtle, t)!,
      surfaceMuted: Color.lerp(surfaceMuted, other.surfaceMuted, t)!,
      borderHairline: Color.lerp(borderHairline, other.borderHairline, t)!,
      borderStrong: Color.lerp(borderStrong, other.borderStrong, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      starkPrimary: Color.lerp(starkPrimary, other.starkPrimary, t)!,
      starkPrimaryActive: Color.lerp(
        starkPrimaryActive,
        other.starkPrimaryActive,
        t,
      )!,
    );
  }
}

/// Sets a text style's weight.
///
/// Uncut Sans is a variable font, so its weight is an axis of the font and
/// must be set as a variation; `fontWeight` is kept in step for anything
/// that falls back to another typeface.
extension WeightedTextStyle on TextStyle {
  TextStyle weighted(int weight) {
    final clamped = weight.clamp(300, AppTypography.heaviest);
    return copyWith(
      fontWeight: FontWeight.values[(clamped ~/ 100) - 1],
      fontVariations: [FontVariation('wght', clamped.toDouble())],
    );
  }
}

/// Convenience accessors: `context.colorTokens.borderHairline`,
/// `context.text.labelMedium`.
///
/// Widgets read styles through these instead of the static token classes so
/// they follow whatever theme is installed above them.
extension AppThemeContext on BuildContext {
  AppColorTokens get colorTokens =>
      Theme.of(this).extension<AppColorTokens>() ?? AppColorTokens.light;

  TextTheme get text => Theme.of(this).textTheme;

  ColorScheme get scheme => Theme.of(this).colorScheme;
}

// ═════════════════════════════════════════════════════════════════════════════
// 6. THEME
// ═════════════════════════════════════════════════════════════════════════════
/// Builds the Material theme from the tokens above.
class AppTheme {
  AppTheme._();

  static ThemeData light() => _build(_lightScheme, AppColorTokens.light);

  static ThemeData dark() => _build(_darkScheme, AppColorTokens.dark);

  static const _lightScheme = ColorScheme(
    brightness: Brightness.light,

    primary: AppColors.primary,
    onPrimary: AppColors.onPrimary,
    primaryContainer: AppColors.primaryContainer,
    onPrimaryContainer: AppColors.onPrimaryContainer,

    secondary: AppColors.secondary,
    onSecondary: AppColors.onSecondary,
    secondaryContainer: AppColors.secondaryContainer,
    onSecondaryContainer: AppColors.onSecondaryContainer,

    tertiary: AppColors.tertiary,
    onTertiary: AppColors.onTertiary,
    tertiaryContainer: AppColors.tertiaryContainer,
    onTertiaryContainer: AppColors.onTertiaryContainer,

    error: AppColors.error,
    onError: AppColors.onError,
    errorContainer: AppColors.errorContainer,
    onErrorContainer: AppColors.onErrorContainer,

    surface: AppColors.surface,
    onSurface: AppColors.onSurface,
    onSurfaceVariant: AppColors.onSurfaceVariant,

    surfaceContainerLowest: AppColors.surfaceContainerLowest,
    surfaceContainerLow: AppColors.surfaceContainerLow,
    surfaceContainer: AppColors.surfaceContainer,
    surfaceContainerHigh: AppColors.surfaceContainerHigh,
    surfaceContainerHighest: AppColors.surfaceContainerHighest,

    outline: AppColors.outline,
    outlineVariant: AppColors.outlineVariant,

    inverseSurface: AppColors.inverseSurface,
    onInverseSurface: AppColors.inverseOnSurface,
    inversePrimary: AppColors.inversePrimary,

    // No elevation tinting — the design forbids shadows/glows.
    surfaceTint: Colors.transparent,
    shadow: Colors.transparent,
    scrim: Colors.transparent,
  );

  static const _darkScheme = ColorScheme(
    brightness: Brightness.dark,

    primary: Color(0xFFFFFFFF),
    onPrimary: Color(0xFF09090B),
    primaryContainer: Color(0xFFE4E4E7),
    onPrimaryContainer: Color(0xFF52525B),

    secondary: Color(0xFFC7C5D0),
    onSecondary: Color(0xFF1A1B23),
    secondaryContainer: Color(0xFF46464F),
    onSecondaryContainer: Color(0xFFE3E1EC),

    tertiary: Color(0xFFFFFFFF),
    onTertiary: Color(0xFF09090B),
    tertiaryContainer: Color(0xFFEBE0DF),
    onTertiaryContainer: Color(0xFF4C4545),

    error: Color(0xFFFFB4AB),
    onError: Color(0xFF690005),
    errorContainer: Color(0xFF93000A),
    onErrorContainer: Color(0xFFFFDAD6),

    surface: Color(0xFF09090B),
    onSurface: Color(0xFFE4E4E7),
    onSurfaceVariant: Color(0xFFC8C5CA),

    surfaceContainerLowest: Color(0xFF000000),
    surfaceContainerLow: Color(0xFF111113),
    surfaceContainer: Color(0xFF18181B),
    surfaceContainerHigh: Color(0xFF27272A),
    surfaceContainerHighest: Color(0xFF3F3F46),

    outline: Color(0xFF919096),
    outlineVariant: Color(0xFF47464A),

    inverseSurface: Color(0xFFE4E4E7),
    onInverseSurface: Color(0xFF2F3132),
    inversePrimary: Color(0xFF5F5E60),

    surfaceTint: Colors.transparent,
    shadow: Colors.transparent,
    scrim: Colors.transparent,
  );

  /// One definition for both modes: every colour below comes from [scheme]
  /// or [tokens], so light and dark cannot drift apart.
  static ThemeData _build(ColorScheme scheme, AppColorTokens tokens) {
    final textTheme = AppTypography.toTextTheme();

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      textTheme: textTheme,
      primaryTextTheme: textTheme,

      // Canvas
      scaffoldBackgroundColor: tokens.canvasWhite,
      canvasColor: tokens.canvasWhite,
      shadowColor: Colors.transparent,

      // Density: compact, so a lot fits without feeling crowded
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,

      // No ripples, no state animations
      splashFactory: NoSplash.splashFactory,
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      hoverColor: tokens.surfaceMuted,
      focusColor: Colors.transparent,

      extensions: <ThemeExtension<dynamic>>[tokens],

      // The back and close arrows Material draws for itself, in our hand.
      actionIconTheme: ActionIconThemeData(
        backButtonIconBuilder: (context) => const DuoIcon(DuoIcons.back),
        closeButtonIconBuilder: (context) => const DuoIcon(DuoIcons.close),
      ),

      // ── App bar ─────────────────────────────────────────────────────────────
      appBarTheme: AppBarTheme(
        backgroundColor: tokens.canvasWhite,
        foregroundColor: tokens.starkPrimary,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: AppTypography.headlineSm.copyWith(
          color: tokens.starkPrimary,
        ),
      ),

      // ── Primary / Elevated button ──────────────────────────────────────────
      elevatedButtonTheme: ElevatedButtonThemeData(
        style:
            ElevatedButton.styleFrom(
              foregroundColor: scheme.onPrimary,
              elevation: 0,
              shadowColor: Colors.transparent,
              surfaceTintColor: Colors.transparent,
              textStyle: AppTypography.bodyMd
                  .weighted(600)
                  .copyWith(color: scheme.onPrimary),
              padding: EdgeInsets.symmetric(
                horizontal: AppSpacing.xl,
                vertical: 14,
              ),
              shape: AppRadius.pill,
            ).copyWith(
              backgroundColor: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.pressed)) {
                  return tokens.starkPrimaryActive;
                }
                if (states.contains(WidgetState.disabled)) {
                  return tokens.surfaceMuted;
                }
                return tokens.starkPrimary;
              }),
              foregroundColor: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.disabled)) {
                  return tokens.textMuted;
                }
                return scheme.onPrimary;
              }),
              overlayColor: WidgetStatePropertyAll(Colors.transparent),
              animationDuration: Duration.zero,
            ),
      ),

      // ── Filled button (mirrors primary) ────────────────────────────────────
      filledButtonTheme: FilledButtonThemeData(
        style:
            FilledButton.styleFrom(
              foregroundColor: scheme.onPrimary,
              elevation: 0,
              textStyle: AppTypography.bodyMd
                  .weighted(600)
                  .copyWith(color: scheme.onPrimary),
              padding: EdgeInsets.symmetric(
                horizontal: AppSpacing.xl,
                vertical: 14,
              ),
              shape: AppRadius.pill,
            ).copyWith(
              backgroundColor: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.pressed)) {
                  return tokens.starkPrimaryActive;
                }
                if (states.contains(WidgetState.disabled)) {
                  return tokens.surfaceMuted;
                }
                return tokens.starkPrimary;
              }),
              overlayColor: WidgetStatePropertyAll(Colors.transparent),
              animationDuration: Duration.zero,
            ),
      ),

      // ── Secondary / Outlined button ────────────────────────────────────────
      outlinedButtonTheme: OutlinedButtonThemeData(
        style:
            OutlinedButton.styleFrom(
              foregroundColor: tokens.starkPrimary,
              elevation: 0,
              shadowColor: Colors.transparent,
              textStyle: AppTypography.bodyMd.weighted(600),
              padding: EdgeInsets.symmetric(
                horizontal: AppSpacing.xl,
                vertical: 14,
              ),
              shape: AppRadius.pill,
            ).copyWith(
              backgroundColor: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.pressed)) {
                  return tokens.surfaceMuted;
                }
                return tokens.canvasWhite;
              }),
              foregroundColor: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.disabled)) {
                  return tokens.textMuted;
                }
                return tokens.starkPrimary;
              }),
              side: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.pressed) ||
                    states.contains(WidgetState.hovered)) {
                  return BorderSide(color: tokens.borderStrong, width: 1);
                }
                return BorderSide(color: tokens.borderHairline, width: 1);
              }),
              overlayColor: WidgetStatePropertyAll(Colors.transparent),
              animationDuration: Duration.zero,
            ),
      ),

      // ── Ghost / Text button ────────────────────────────────────────────────
      // NOTE: the "1px bottom underline" interaction state from the spec is
      // not expressible via ButtonStyle — implement via a custom widget if
      // needed. The theme handles the colour shift.
      textButtonTheme: TextButtonThemeData(
        style:
            TextButton.styleFrom(
              textStyle: AppTypography.bodyMd,
              padding: EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              shape: AppRadius.pill,
            ).copyWith(
              foregroundColor: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.disabled)) {
                  return scheme.outlineVariant;
                }
                if (states.contains(WidgetState.pressed) ||
                    states.contains(WidgetState.hovered)) {
                  return tokens.starkPrimary;
                }
                return tokens.textSecondary;
              }),
              overlayColor: WidgetStatePropertyAll(Colors.transparent),
              animationDuration: Duration.zero,
            ),
      ),

      // ── Inputs ─────────────────────────────────────────────────────────────
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        // A soft fill rather than a bare outline: depth from tone.
        fillColor: tokens.surfaceSubtle,
        isDense: true,
        contentPadding: EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: 14,
        ),
        hintStyle: AppTypography.bodyMd.copyWith(color: tokens.textMuted),
        labelStyle: AppTypography.labelLg.copyWith(color: tokens.textMuted),
        floatingLabelStyle: AppTypography.labelLg.copyWith(
          color: tokens.starkPrimary,
        ),
        helperStyle: AppTypography.labelMd.copyWith(color: tokens.textMuted),
        errorStyle: AppTypography.labelMd.copyWith(color: scheme.error),
        counterStyle: AppTypography.labelSm.copyWith(color: tokens.textMuted),
        border: _inputBorder(tokens.borderHairline),
        enabledBorder: _inputBorder(tokens.borderHairline),
        focusedBorder: _inputBorder(tokens.starkPrimary),
        errorBorder: _inputBorder(scheme.error),
        focusedErrorBorder: _inputBorder(scheme.error),
        disabledBorder: _inputBorder(scheme.surfaceContainerHigh),
      ),

      textSelectionTheme: TextSelectionThemeData(
        cursorColor: tokens.starkPrimary,
        selectionColor: tokens.starkPrimary.withValues(alpha: 0.15),
        selectionHandleColor: tokens.starkPrimary,
      ),

      // ── Chips & badges ─────────────────────────────────────────────────────
      chipTheme: ChipThemeData(
        backgroundColor: tokens.surfaceMuted,
        selectedColor: tokens.starkPrimary,
        disabledColor: scheme.surfaceContainerHigh,
        side: BorderSide(color: tokens.borderHairline, width: 1),
        shape: AppRadius.pill,
        labelStyle: AppTypography.labelSm.copyWith(color: tokens.starkPrimary),
        secondaryLabelStyle: AppTypography.labelSm.copyWith(
          color: scheme.onPrimary,
        ),
        padding: EdgeInsets.symmetric(horizontal: AppSpacing.sm),
        labelPadding: EdgeInsets.symmetric(horizontal: AppSpacing.sm),
        showCheckmark: false,
        elevation: 0,
        pressElevation: 0,
      ),

      // ── Checkbox ───────────────────────────────────────────────────────────
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(borderRadius: AppRadius.rXs),
        side: BorderSide(color: tokens.borderStrong, width: 1),
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return tokens.starkPrimary;
          }
          return tokens.canvasWhite;
        }),
        checkColor: WidgetStatePropertyAll(scheme.onPrimary),
        overlayColor: WidgetStatePropertyAll(Colors.transparent),
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity.compact,
      ),

      // ── Radio ──────────────────────────────────────────────────────────────
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return tokens.starkPrimary;
          }
          return tokens.canvasWhite;
        }),
        overlayColor: WidgetStatePropertyAll(Colors.transparent),
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity.compact,
      ),

      // ── Switch (pill allowed for toggles) ─────────────────────────────────
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return scheme.onPrimary;
          }
          // A canvas-coloured thumb would vanish into the dark track.
          return scheme.brightness == Brightness.dark
              ? tokens.textMuted
              : tokens.canvasWhite;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return tokens.starkPrimary;
          }
          return tokens.surfaceMuted;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return Colors.transparent;
          }
          return tokens.borderStrong;
        }),
        overlayColor: WidgetStatePropertyAll(Colors.transparent),
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),

      // ── Divider / hairline ─────────────────────────────────────────────────
      dividerTheme: DividerThemeData(
        color: tokens.borderHairline,
        thickness: 1,
        space: 1,
      ),

      // ── Card ───────────────────────────────────────────────────────────────
      cardTheme: CardThemeData(
        color: tokens.surfaceSubtle,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.rXl,
          side: BorderSide(color: tokens.borderHairline, width: 1),
        ),
      ),

      // ── List tiles / row items ────────────────────────────────────────────
      listTileTheme: ListTileThemeData(
        tileColor: Colors.transparent,
        selectedTileColor: tokens.surfaceMuted,
        iconColor: tokens.textSecondary,
        textColor: tokens.starkPrimary,
        selectedColor: tokens.starkPrimary,
        contentPadding: EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.sm,
        ),
        dense: true,
        shape: RoundedRectangleBorder(),
        titleTextStyle: AppTypography.bodyMd.copyWith(
          color: tokens.starkPrimary,
        ),
        subtitleTextStyle: AppTypography.bodySm.copyWith(
          color: tokens.textMuted,
        ),
        leadingAndTrailingTextStyle: AppTypography.labelMd.copyWith(
          color: tokens.textMuted,
        ),
      ),

      // ── Dialog ─────────────────────────────────────────────────────────────
      dialogTheme: DialogThemeData(
        backgroundColor: tokens.canvasWhite,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.rXl,
          side: BorderSide(color: tokens.borderHairline, width: 1),
        ),
        titleTextStyle: AppTypography.headlineSm.copyWith(
          color: tokens.starkPrimary,
        ),
        contentTextStyle: AppTypography.bodyMd.copyWith(
          color: tokens.starkPrimary,
        ),
      ),

      // ── Bottom sheet ──────────────────────────────────────────────────────
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: tokens.canvasWhite,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.transparent,
        elevation: 0,
        modalElevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.xl),
          ),
          side: BorderSide(color: tokens.borderHairline, width: 1),
        ),
      ),

      // ── Snackbar ───────────────────────────────────────────────────────────
      snackBarTheme: SnackBarThemeData(
        backgroundColor: tokens.starkPrimary,
        contentTextStyle: AppTypography.bodyMd.copyWith(
          color: scheme.onPrimary,
        ),
        actionTextColor: scheme.onPrimary,
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.rMd),
      ),

      // ── Tooltip ────────────────────────────────────────────────────────────
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: tokens.starkPrimary,
          borderRadius: AppRadius.rSm,
        ),
        textStyle: AppTypography.labelSm.copyWith(color: scheme.onPrimary),
        padding: EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
      ),

      // ── Progress ───────────────────────────────────────────────────────────
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: tokens.starkPrimary,
        linearTrackColor: tokens.surfaceMuted,
        circularTrackColor: tokens.surfaceMuted,
        refreshBackgroundColor: Colors.transparent,
      ),

      // ── Menus / popups ────────────────────────────────────────────────────
      popupMenuTheme: PopupMenuThemeData(
        color: tokens.canvasWhite,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.rMd,
          side: BorderSide(color: tokens.borderHairline, width: 1),
        ),
        textStyle: AppTypography.bodyMd.copyWith(color: tokens.starkPrimary),
      ),

      menuTheme: MenuThemeData(
        style: MenuStyle(
          backgroundColor: WidgetStatePropertyAll(tokens.canvasWhite),
          surfaceTintColor: WidgetStatePropertyAll(Colors.transparent),
          elevation: WidgetStatePropertyAll(0),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: AppRadius.rMd,
              side: BorderSide(color: tokens.borderHairline, width: 1),
            ),
          ),
        ),
      ),
    );
  }

  static InputBorder _inputBorder(Color color) => OutlineInputBorder(
    borderRadius: AppRadius.rMd,
    borderSide: BorderSide(color: color, width: 1),
  );
}
