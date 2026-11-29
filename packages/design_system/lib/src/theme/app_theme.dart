import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:gys_design_system/src/tokens/app_colors.dart';
import 'package:gys_design_system/src/tokens/app_metrics.dart';
import 'package:gys_design_system/src/tokens/app_typography.dart';
import 'package:material_ui/material_ui.dart';

/// Builds full Material 3 [ThemeData] from tokens.
///
/// Every colour slot of [ColorScheme] is set explicitly so no Material default
/// (purple seed, tinted elevation) can leak into a component.
abstract final class AppTheme {
  static ThemeData light(Locale locale) => _build(AppColors.light, Brightness.light, locale);

  static ThemeData dark(Locale locale) => _build(AppColors.dark, Brightness.dark, locale);

  static ColorScheme scheme(AppColors c, Brightness b) => ColorScheme(
    brightness: b,
    primary: c.primary,
    onPrimary: c.onPrimary,
    primaryContainer: c.primarySoft,
    onPrimaryContainer: c.primary,
    primaryFixed: c.primarySoft,
    primaryFixedDim: c.primarySoft,
    onPrimaryFixed: c.primary,
    onPrimaryFixedVariant: c.primary,
    secondary: c.ink,
    onSecondary: c.bg,
    secondaryContainer: c.primarySoft,
    onSecondaryContainer: c.primary,
    secondaryFixed: c.primarySoft,
    secondaryFixedDim: c.primarySoft,
    onSecondaryFixed: c.primary,
    onSecondaryFixedVariant: c.primary,
    tertiary: c.accentText,
    onTertiary: c.bg,
    tertiaryContainer: c.accentSoft,
    onTertiaryContainer: c.ink,
    tertiaryFixed: c.accentSoft,
    tertiaryFixedDim: c.accentSoft,
    onTertiaryFixed: c.ink,
    onTertiaryFixedVariant: c.ink,
    error: c.error,
    onError: b == Brightness.light ? const Color(0xFFFFFFFF) : c.bg,
    errorContainer: c.errorSoft,
    onErrorContainer: c.error,
    surface: c.bg,
    onSurface: c.ink,
    onSurfaceVariant: c.ink2,
    surfaceDim: c.surfaceSunken,
    surfaceBright: c.surface,
    surfaceContainerLowest: c.surface,
    surfaceContainerLow: c.surface,
    surfaceContainer: c.surface,
    surfaceContainerHigh: c.surfaceSunken,
    surfaceContainerHighest: c.surfaceSunken,
    outline: c.ink3,
    outlineVariant: c.border,
    shadow: c.shadow,
    scrim: c.scrim,
    inverseSurface: c.ink,
    onInverseSurface: c.bg,
    inversePrimary: b == Brightness.light ? AppColors.dark.primary : AppColors.light.primary,
    surfaceTint: const Color(0x00000000),
  );

  static ThemeData _build(AppColors c, Brightness b, Locale locale) {
    final cs = scheme(c, b);
    final t = AppTypography.forLocale(locale, ink: c.ink);

    final textTheme = TextTheme(
      displayLarge: t.display,
      displayMedium: t.display,
      displaySmall: t.display,
      headlineLarge: t.h1,
      headlineMedium: t.h1,
      headlineSmall: t.h2,
      titleLarge: t.h2,
      titleMedium: t.h3,
      titleSmall: t.label,
      bodyLarge: t.bodyLg,
      bodyMedium: t.body,
      bodySmall: t.bodySm,
      labelLarge: t.label,
      labelMedium: t.caption,
      labelSmall: t.overline,
    );

    const shape8 = RoundedRectangleBorder(borderRadius: AppRadius.smAll);
    const stadium = StadiumBorder();
    const minButton = WidgetStatePropertyAll(Size(64, AppSpacing.minTouch));
    final buttonText = WidgetStatePropertyAll(t.label);
    final hairline = BorderSide(color: c.border);

    return ThemeData(
      useMaterial3: true,
      brightness: b,
      colorScheme: cs,
      textTheme: textTheme,
      fontFamily: t.body.fontFamily,
      fontFamilyFallback: AppFonts.fallback,
      scaffoldBackgroundColor: c.bg,
      canvasColor: c.bg,
      dividerColor: c.border,
      splashFactory: InkRipple.splashFactory,
      highlightColor: c.ink.withValues(alpha: 0.04),
      splashColor: c.ink.withValues(alpha: 0.06),
      materialTapTargetSize: MaterialTapTargetSize.padded,
      visualDensity: VisualDensity.standard,
      extensions: <ThemeExtension<dynamic>>[
        c,
        t,
        const AppSpacing(),
        const AppRadius(),
        const AppMotion(),
      ],
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
        },
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: c.bg,
        foregroundColor: c.ink,
        surfaceTintColor: const Color(0x00000000),
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: t.h3,
        systemOverlayStyle: b == Brightness.light
            ? SystemUiOverlayStyle.dark.copyWith(statusBarColor: const Color(0x00000000))
            : SystemUiOverlayStyle.light.copyWith(statusBarColor: const Color(0x00000000)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: ButtonStyle(
          minimumSize: minButton,
          textStyle: buttonText,
          shape: const WidgetStatePropertyAll(stadium),
          padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: AppSpacing.s24)),
          backgroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.disabled) ? c.surfaceSunken : c.primary,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.disabled) ? c.ink3 : c.onPrimary,
          ),
          overlayColor: WidgetStatePropertyAll(c.onPrimary.withValues(alpha: 0.08)),
          elevation: const WidgetStatePropertyAll(0),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: ButtonStyle(
          minimumSize: minButton,
          textStyle: buttonText,
          shape: const WidgetStatePropertyAll(stadium),
          padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: AppSpacing.s24)),
          foregroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.disabled) ? c.ink3 : c.ink,
          ),
          side: WidgetStateProperty.resolveWith(
            (s) => BorderSide(color: s.contains(WidgetState.disabled) ? c.border : c.ink3),
          ),
          overlayColor: WidgetStatePropertyAll(c.ink.withValues(alpha: 0.06)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: ButtonStyle(
          minimumSize: minButton,
          textStyle: buttonText,
          shape: const WidgetStatePropertyAll(stadium),
          foregroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.disabled) ? c.ink3 : c.primary,
          ),
          overlayColor: WidgetStatePropertyAll(c.primary.withValues(alpha: 0.06)),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size.square(AppSpacing.minTouch)),
          foregroundColor: WidgetStatePropertyAll(c.ink),
          overlayColor: WidgetStatePropertyAll(c.ink.withValues(alpha: 0.06)),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: c.surface,
        selectedColor: c.primary,
        disabledColor: c.surfaceSunken,
        labelStyle: t.label.copyWith(color: c.ink),
        secondaryLabelStyle: t.label.copyWith(color: c.onPrimary),
        side: hairline,
        shape: shape8,
        showCheckmark: false,
        checkmarkColor: c.onPrimary,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s12, vertical: AppSpacing.s8),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.surface,
        hintStyle: t.body.copyWith(color: c.ink3),
        labelStyle: t.body.copyWith(color: c.ink2),
        floatingLabelStyle: t.caption.copyWith(color: c.ink2),
        helperStyle: t.bodySm.copyWith(color: c.ink2),
        errorStyle: t.bodySm.copyWith(color: c.error),
        prefixStyle: t.body.copyWith(color: c.ink2),
        suffixStyle: t.body.copyWith(color: c.ink2),
        contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16, vertical: AppSpacing.s16),
        border: OutlineInputBorder(borderRadius: AppRadius.smAll, borderSide: hairline),
        enabledBorder: OutlineInputBorder(borderRadius: AppRadius.smAll, borderSide: hairline),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadius.smAll,
          borderSide: BorderSide(color: c.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(borderRadius: AppRadius.smAll, borderSide: BorderSide(color: c.error)),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: AppRadius.smAll,
          borderSide: BorderSide(color: c.error, width: 1.5),
        ),
        disabledBorder: OutlineInputBorder(borderRadius: AppRadius.smAll, borderSide: hairline),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: c.primary,
        selectionColor: c.primary.withValues(alpha: 0.18),
        selectionHandleColor: c.primary,
      ),
      cardTheme: CardThemeData(
        color: c.surface,
        surfaceTintColor: const Color(0x00000000),
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.mdAll, side: hairline),
      ),
      dividerTheme: DividerThemeData(color: c.border, thickness: 1, space: 1),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: const Color(0x00000000),
        elevation: 0,
        height: 72,
        indicatorColor: c.primarySoft,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (s) => t.caption.copyWith(
            color: s.contains(WidgetState.selected) ? c.primary : c.ink2,
            fontWeight: s.contains(WidgetState.selected) ? FontWeight.w600 : FontWeight.w500,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (s) => IconThemeData(size: 24, color: s.contains(WidgetState.selected) ? c.primary : c.ink2),
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: c.surface,
        indicatorColor: c.primarySoft,
        selectedIconTheme: IconThemeData(color: c.primary),
        unselectedIconTheme: IconThemeData(color: c.ink2),
        selectedLabelTextStyle: t.caption.copyWith(color: c.primary, fontWeight: FontWeight.w600),
        unselectedLabelTextStyle: t.caption.copyWith(color: c.ink2),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: const Color(0x00000000),
        modalBackgroundColor: c.surface,
        modalBarrierColor: c.scrim,
        elevation: 0,
        showDragHandle: true,
        dragHandleColor: c.border,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
          side: hairline,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: const Color(0x00000000),
        elevation: 0,
        barrierColor: c.scrim,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.lgAll),
        titleTextStyle: t.h2,
        contentTextStyle: t.body.copyWith(color: c.ink2),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: c.ink,
        contentTextStyle: t.body.copyWith(color: c.bg),
        actionTextColor: b == Brightness.light ? AppColors.dark.primary : AppColors.light.primary,
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? c.onPrimary : c.ink3,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? c.primary : c.surfaceSunken,
        ),
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? c.primary : c.ink3,
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? c.primary : const Color(0x00000000),
        ),
        checkColor: WidgetStatePropertyAll(c.onPrimary),
        side: BorderSide(color: c.ink3, width: 1.5),
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(4))),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? c.primary : c.ink3,
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: c.primary,
        linearTrackColor: c.surfaceSunken,
        circularTrackColor: const Color(0x00000000),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: c.ink2,
        textColor: c.ink,
        titleTextStyle: t.body.copyWith(color: c.ink, fontWeight: FontWeight.w500),
        subtitleTextStyle: t.bodySm.copyWith(color: c.ink2),
        minVerticalPadding: AppSpacing.s12,
        contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(color: c.ink, borderRadius: AppRadius.smAll),
        textStyle: t.bodySm.copyWith(color: c.bg),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: c.primary,
        foregroundColor: c.onPrimary,
        elevation: 0,
        focusElevation: 0,
        hoverElevation: 0,
        highlightElevation: 0,
        shape: const StadiumBorder(),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: c.primary,
        unselectedLabelColor: c.ink2,
        labelStyle: t.label,
        unselectedLabelStyle: t.label.copyWith(fontWeight: FontWeight.w500),
        indicatorColor: c.primary,
        dividerColor: c.border,
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? c.primarySoft : c.surface,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? c.primary : c.ink,
          ),
          side: WidgetStatePropertyAll(hairline),
          textStyle: buttonText,
        ),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: const Color(0x00000000),
        headerBackgroundColor: c.surface,
        headerForegroundColor: c.ink,
        todayBorder: BorderSide(color: c.primary),
        dayForegroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? c.onPrimary
              : s.contains(WidgetState.disabled)
              ? c.ink3
              : c.ink,
        ),
        dayBackgroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? c.primary : const Color(0x00000000),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: c.surface,
        surfaceTintColor: const Color(0x00000000),
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.mdAll, side: hairline),
        textStyle: t.body,
      ),
      searchBarTheme: SearchBarThemeData(
        backgroundColor: WidgetStatePropertyAll(c.surface),
        surfaceTintColor: const WidgetStatePropertyAll(Color(0x00000000)),
        elevation: const WidgetStatePropertyAll(0),
        side: WidgetStatePropertyAll(hairline),
        textStyle: WidgetStatePropertyAll(t.body),
        hintStyle: WidgetStatePropertyAll(t.body.copyWith(color: c.ink3)),
        shape: const WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: AppRadius.mdAll)),
      ),
      badgeTheme: BadgeThemeData(backgroundColor: c.primary, textColor: c.onPrimary),
    );
  }
}
