import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

// ═════════════════════════════════════════════════════════════════════════════
// 1. COLORS
// ═════════════════════════════════════════════════════════════════════════════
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
class AppTypography {
  AppTypography._();

  static const String displayFamily = 'Space Grotesk';
  static const String bodyFamily = 'Geist';
  static const String monoFamily = 'Space Mono';

  static TextStyle _style(
    String family, {
    required double size,
    required double lineHeight,
    required FontWeight weight,
    required double letterSpacing,
  }) {
    return GoogleFonts.getFont(
      family,
      textStyle: TextStyle(
        fontSize: size,
        height: lineHeight / size,
        fontWeight: weight,
        letterSpacing: letterSpacing,
      ),
    );
  }

  // ── Display / Headlines — Space Grotesk ───────────────────────────────────
  static final headlineXl = _style(
    displayFamily,
    size: 40,
    lineHeight: 44,
    weight: FontWeight.w600,
    letterSpacing: -1.6,
  );
  static final headlineXlMobile = _style(
    displayFamily,
    size: 30,
    lineHeight: 34,
    weight: FontWeight.w600,
    letterSpacing: -0.9,
  );
  static final headlineLg = _style(
    displayFamily,
    size: 28,
    lineHeight: 32,
    weight: FontWeight.w600,
    letterSpacing: -0.84,
  );
  static final headlineMd = _style(
    displayFamily,
    size: 22,
    lineHeight: 28,
    weight: FontWeight.w500,
    letterSpacing: -0.44,
  );
  static final headlineSm = _style(
    displayFamily,
    size: 18,
    lineHeight: 24,
    weight: FontWeight.w500,
    letterSpacing: -0.18,
  );

  // ── Body — Geist ──────────────────────────────────────────────────────────
  static final bodyLg = _style(
    bodyFamily,
    size: 16,
    lineHeight: 24,
    weight: FontWeight.w400,
    letterSpacing: -0.16,
  );
  static final bodyMd = _style(
    bodyFamily,
    size: 14,
    lineHeight: 20,
    weight: FontWeight.w400,
    letterSpacing: 0,
  );
  static final bodySm = _style(
    bodyFamily,
    size: 12,
    lineHeight: 16,
    weight: FontWeight.w400,
    letterSpacing: 0,
  );

  // ── Labels — Space Mono (uppercase at usage site) ─────────────────────────
  static final labelLg = _style(
    monoFamily,
    size: 13,
    lineHeight: 18,
    weight: FontWeight.w500,
    letterSpacing: 0.52,
  );
  static final labelMd = _style(
    monoFamily,
    size: 11,
    lineHeight: 14,
    weight: FontWeight.w400,
    letterSpacing: 0.66,
  );
  static final labelSm = _style(
    monoFamily,
    size: 10,
    lineHeight: 12,
    weight: FontWeight.w400,
    letterSpacing: 0.8,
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
      titleMedium: bodyLg.copyWith(fontWeight: FontWeight.w500),
      titleSmall: bodyMd.copyWith(fontWeight: FontWeight.w500),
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
class AppRadius {
  AppRadius._();

  static const double sm = 2.0; // 0.125rem — micro indicators
  static const double base = 4.0; // 0.25rem — default controls
  static const double md = 6.0; // 0.375rem
  static const double lg = 8.0; // 0.5rem  — container sheets / cards
  static const double xl = 12.0; // 0.75rem
  static const double full = 9999.0;

  static const BorderRadius rSm = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius rBase = BorderRadius.all(Radius.circular(base));
  static const BorderRadius rMd = BorderRadius.all(Radius.circular(md));
  static const BorderRadius rLg = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius rXl = BorderRadius.all(Radius.circular(xl));
}

// ═════════════════════════════════════════════════════════════════════════════
// 5. THEME EXTENSION — custom tokens not covered by ColorScheme
// ═════════════════════════════════════════════════════════════════════════════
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

/// Convenience accessor: `context.colorTokens.borderHairline`
extension AppThemeContext on BuildContext {
  AppColorTokens get colorTokens =>
      Theme.of(this).extension<AppColorTokens>() ?? AppColorTokens.light;
}

// ═════════════════════════════════════════════════════════════════════════════
// 6. THEME
// ═════════════════════════════════════════════════════════════════════════════
class AppTheme {
  AppTheme._();

  static ThemeData light() {
    final textTheme = AppTypography.toTextTheme();

    const colorScheme = ColorScheme(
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

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      textTheme: textTheme,
      primaryTextTheme: textTheme,

      // Canvas
      scaffoldBackgroundColor: AppColors.canvasWhite,
      canvasColor: AppColors.canvasWhite,
      shadowColor: Colors.transparent,

      // Density — industrial compactness
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,

      // No ripples, no state animations
      splashFactory: NoSplash.splashFactory,
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      hoverColor: AppColors.surfaceMuted,
      focusColor: Colors.transparent,

      extensions: const <ThemeExtension<dynamic>>[AppColorTokens.light],

      // ── App bar ─────────────────────────────────────────────────────────────
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.canvasWhite,
        foregroundColor: AppColors.starkPrimary,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: AppTypography.headlineSm.copyWith(
          color: AppColors.starkPrimary,
        ),
        shape: const Border(
          bottom: BorderSide(color: AppColors.borderHairline, width: 1),
        ),
      ),

      // ── Primary / Elevated button ──────────────────────────────────────────
      elevatedButtonTheme: ElevatedButtonThemeData(
        style:
            ElevatedButton.styleFrom(
              foregroundColor: AppColors.onPrimary,
              elevation: 0,
              shadowColor: Colors.transparent,
              surfaceTintColor: Colors.transparent,
              textStyle: AppTypography.bodyMd.copyWith(
                fontWeight: FontWeight.w500,
                color: AppColors.onPrimary,
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              shape: const RoundedRectangleBorder(
                borderRadius: AppRadius.rBase,
              ),
            ).copyWith(
              backgroundColor: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.pressed)) {
                  return AppColors.starkPrimaryActive;
                }
                if (states.contains(WidgetState.disabled)) {
                  return AppColors.surfaceMuted;
                }
                return AppColors.starkPrimary;
              }),
              foregroundColor: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.disabled)) {
                  return AppColors.textMuted;
                }
                return AppColors.onPrimary;
              }),
              overlayColor: const WidgetStatePropertyAll(Colors.transparent),
              animationDuration: Duration.zero,
            ),
      ),

      // ── Filled button (mirrors primary) ────────────────────────────────────
      filledButtonTheme: FilledButtonThemeData(
        style:
            FilledButton.styleFrom(
              foregroundColor: AppColors.onPrimary,
              elevation: 0,
              textStyle: AppTypography.bodyMd.copyWith(
                fontWeight: FontWeight.w500,
                color: AppColors.onPrimary,
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              shape: const RoundedRectangleBorder(
                borderRadius: AppRadius.rBase,
              ),
            ).copyWith(
              backgroundColor: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.pressed)) {
                  return AppColors.starkPrimaryActive;
                }
                if (states.contains(WidgetState.disabled)) {
                  return AppColors.surfaceMuted;
                }
                return AppColors.starkPrimary;
              }),
              overlayColor: const WidgetStatePropertyAll(Colors.transparent),
              animationDuration: Duration.zero,
            ),
      ),

      // ── Secondary / Outlined button ────────────────────────────────────────
      outlinedButtonTheme: OutlinedButtonThemeData(
        style:
            OutlinedButton.styleFrom(
              foregroundColor: AppColors.starkPrimary,
              elevation: 0,
              shadowColor: Colors.transparent,
              textStyle: AppTypography.bodyMd.copyWith(
                fontWeight: FontWeight.w500,
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              shape: const RoundedRectangleBorder(
                borderRadius: AppRadius.rBase,
              ),
            ).copyWith(
              backgroundColor: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.pressed)) {
                  return AppColors.surfaceMuted;
                }
                return AppColors.canvasWhite;
              }),
              foregroundColor: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.disabled)) {
                  return AppColors.textMuted;
                }
                return AppColors.starkPrimary;
              }),
              side: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.pressed) ||
                    states.contains(WidgetState.hovered)) {
                  return const BorderSide(
                    color: AppColors.borderStrong,
                    width: 1,
                  );
                }
                return const BorderSide(
                  color: AppColors.borderHairline,
                  width: 1,
                );
              }),
              overlayColor: const WidgetStatePropertyAll(Colors.transparent),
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
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              shape: const RoundedRectangleBorder(
                borderRadius: AppRadius.rBase,
              ),
            ).copyWith(
              foregroundColor: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.disabled)) {
                  return AppColors.outlineVariant;
                }
                if (states.contains(WidgetState.pressed) ||
                    states.contains(WidgetState.hovered)) {
                  return AppColors.starkPrimary;
                }
                return AppColors.textSecondary;
              }),
              overlayColor: const WidgetStatePropertyAll(Colors.transparent),
              animationDuration: Duration.zero,
            ),
      ),

      // ── Inputs ─────────────────────────────────────────────────────────────
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.canvasWhite,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
        hintStyle: AppTypography.bodyMd.copyWith(color: AppColors.textMuted),
        labelStyle: AppTypography.labelLg.copyWith(color: AppColors.textMuted),
        floatingLabelStyle: AppTypography.labelLg.copyWith(
          color: AppColors.starkPrimary,
        ),
        helperStyle: AppTypography.labelMd.copyWith(color: AppColors.textMuted),
        errorStyle: AppTypography.labelMd.copyWith(color: AppColors.error),
        counterStyle: AppTypography.labelSm.copyWith(
          color: AppColors.textMuted,
        ),
        border: _inputBorder(AppColors.borderHairline),
        enabledBorder: _inputBorder(AppColors.borderHairline),
        focusedBorder: _inputBorder(AppColors.starkPrimary),
        errorBorder: _inputBorder(AppColors.error),
        focusedErrorBorder: _inputBorder(AppColors.error),
        disabledBorder: _inputBorder(AppColors.surfaceContainerHigh),
      ),

      textSelectionTheme: TextSelectionThemeData(
        cursorColor: AppColors.starkPrimary,
        selectionColor: AppColors.starkPrimary.withOpacity(0.15),
        selectionHandleColor: AppColors.starkPrimary,
      ),

      // ── Chips & badges ─────────────────────────────────────────────────────
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.surfaceMuted,
        selectedColor: AppColors.starkPrimary,
        disabledColor: AppColors.surfaceContainerHigh,
        side: const BorderSide(color: AppColors.borderHairline, width: 1),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.rBase),
        labelStyle: AppTypography.labelSm.copyWith(
          color: AppColors.starkPrimary,
          fontWeight: FontWeight.w500,
        ),
        secondaryLabelStyle: AppTypography.labelSm.copyWith(
          color: AppColors.onPrimary,
        ),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
        labelPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
        showCheckmark: false,
        elevation: 0,
        pressElevation: 0,
      ),

      // ── Checkbox ───────────────────────────────────────────────────────────
      checkboxTheme: CheckboxThemeData(
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.rSm),
        side: const BorderSide(color: AppColors.borderStrong, width: 1),
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.starkPrimary;
          }
          return AppColors.canvasWhite;
        }),
        checkColor: const WidgetStatePropertyAll(AppColors.onPrimary),
        overlayColor: const WidgetStatePropertyAll(Colors.transparent),
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity.compact,
      ),

      // ── Radio ──────────────────────────────────────────────────────────────
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.starkPrimary;
          }
          return AppColors.canvasWhite;
        }),
        overlayColor: const WidgetStatePropertyAll(Colors.transparent),
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity.compact,
      ),

      // ── Switch (pill allowed for toggles) ─────────────────────────────────
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.onPrimary;
          }
          return AppColors.canvasWhite;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.starkPrimary;
          }
          return AppColors.surfaceMuted;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return Colors.transparent;
          }
          return AppColors.borderStrong;
        }),
        overlayColor: const WidgetStatePropertyAll(Colors.transparent),
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),

      // ── Divider / hairline ─────────────────────────────────────────────────
      dividerTheme: const DividerThemeData(
        color: AppColors.borderHairline,
        thickness: 1,
        space: 1,
      ),

      // ── Card ───────────────────────────────────────────────────────────────
      cardTheme: CardThemeData(
        color: AppColors.surfaceSubtle,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: const RoundedRectangleBorder(
          borderRadius: AppRadius.rLg,
          side: BorderSide(color: AppColors.borderHairline, width: 1),
        ),
      ),

      // ── List tiles / row items ────────────────────────────────────────────
      listTileTheme: ListTileThemeData(
        tileColor: Colors.transparent,
        selectedTileColor: AppColors.surfaceMuted,
        iconColor: AppColors.textSecondary,
        textColor: AppColors.starkPrimary,
        selectedColor: AppColors.starkPrimary,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.sm,
        ),
        dense: true,
        shape: const RoundedRectangleBorder(),
        titleTextStyle: AppTypography.bodyMd.copyWith(
          color: AppColors.starkPrimary,
        ),
        subtitleTextStyle: AppTypography.bodySm.copyWith(
          color: AppColors.textMuted,
        ),
        leadingAndTrailingTextStyle: AppTypography.labelMd.copyWith(
          color: AppColors.textMuted,
        ),
      ),

      // ── Dialog ─────────────────────────────────────────────────────────────
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.canvasWhite,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.transparent,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: AppRadius.rLg,
          side: BorderSide(color: AppColors.borderStrong, width: 1),
        ),
        titleTextStyle: AppTypography.headlineSm.copyWith(
          color: AppColors.starkPrimary,
        ),
        contentTextStyle: AppTypography.bodyMd.copyWith(
          color: AppColors.starkPrimary,
        ),
      ),

      // ── Bottom sheet ──────────────────────────────────────────────────────
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.canvasWhite,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.transparent,
        elevation: 0,
        modalElevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.lg),
          ),
          side: BorderSide(color: AppColors.borderStrong, width: 1),
        ),
      ),

      // ── Snackbar ───────────────────────────────────────────────────────────
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.starkPrimary,
        contentTextStyle: AppTypography.bodyMd.copyWith(
          color: AppColors.onPrimary,
        ),
        actionTextColor: AppColors.onPrimary,
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.rBase),
      ),

      // ── Tooltip ────────────────────────────────────────────────────────────
      tooltipTheme: TooltipThemeData(
        decoration: const BoxDecoration(
          color: AppColors.starkPrimary,
          borderRadius: AppRadius.rSm,
        ),
        textStyle: AppTypography.labelSm.copyWith(color: AppColors.onPrimary),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
      ),

      // ── Progress ───────────────────────────────────────────────────────────
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.starkPrimary,
        linearTrackColor: AppColors.surfaceMuted,
        circularTrackColor: AppColors.surfaceMuted,
        refreshBackgroundColor: Colors.transparent,
      ),

      // ── Menus / popups ────────────────────────────────────────────────────
      popupMenuTheme: PopupMenuThemeData(
        color: AppColors.canvasWhite,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: AppRadius.rLg,
          side: BorderSide(color: AppColors.borderHairline, width: 1),
        ),
        textStyle: AppTypography.bodyMd.copyWith(color: AppColors.starkPrimary),
      ),

      menuTheme: MenuThemeData(
        style: MenuStyle(
          backgroundColor: const WidgetStatePropertyAll(AppColors.canvasWhite),
          surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
          elevation: const WidgetStatePropertyAll(0),
          shape: const WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: AppRadius.rLg,
              side: BorderSide(color: AppColors.borderHairline, width: 1),
            ),
          ),
        ),
      ),
    );
  }

  static InputBorder _inputBorder(Color color) => OutlineInputBorder(
    borderRadius: AppRadius.rBase,
    borderSide: BorderSide(color: color, width: 1),
  );
}

// ═════════════════════════════════════════════════════════════════════════════
// USAGE
// ═════════════════════════════════════════════════════════════════════════════
//
// void main() => runApp(
//   MaterialApp(
//     theme: AppTheme.light(),
//     home: const HomeScreen(),
//   ),
// );
//
// Access custom tokens inside any widget:
//
//   final t = context.colorTokens;
//   Container(
//     decoration: BoxDecoration(
//       color: t.surfaceSubtle,
//       border: Border.all(color: t.borderHairline),
//       borderRadius: AppRadius.rLg,
//     ),
//   );
//
// Mono labels:
//
//   Text('MEM-084', style: AppTypography.labelSm)
//     ..apply-toUpperCase
//   // → Text('MEM-084'.toUpperCase(), style: AppTypography.labelSm)
// ═════════════════════════════════════════════════════════════════════════════
