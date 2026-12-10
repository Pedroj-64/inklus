// SPDX-License-Identifier: GPL-3.0-or-later
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'inklus_colors.dart';
import 'tokens.dart';

/// Construye los [ThemeData] de Inklus (claro y oscuro).
///
/// Reglas:
/// - Todo color de interfaz sale de `Theme.of(context).colorScheme` o de
///   [InklusColors] (`context.inklus`). Nada de `Colors.white`/`Color(0x…)`
///   sueltos en los widgets.
/// - La escala tipográfica está pensada para tablet (nada por debajo de
///   12 pt; texto de interfaz habitual 14–16 pt).
/// - Los componentes (diálogos, hojas, snackbars, sliders…) se configuran
///   aquí una vez, no en cada pantalla.
abstract final class AppTheme {
  /// Color de marca (azul tinta).
  static const Color seed = Color(0xFF3B6FF6);

  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final extra = isDark ? InklusColors.dark : InklusColors.light;
    final scheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: brightness,
      // fidelity: respeta el tono de la marca (tonalSpot lo vira a violeta).
      dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
    ).copyWith(
      error: extra.danger,
      primary: isDark ? const Color(0xFF9DB4FF) : const Color(0xFF2F5BE0),
      // Lo seleccionado se marca con marcatextos, como en los apuntes.
      secondaryContainer: isDark ? const Color(0xFF5C4A12) : const Color(0xFFFFE08A),
      onSecondaryContainer: isDark ? const Color(0xFFFFE9AE) : extra.onMarker,
      primaryContainer: isDark ? const Color(0xFF5C4A12) : const Color(0xFFFFE08A),
      onPrimaryContainer: isDark ? const Color(0xFFFFE9AE) : extra.onMarker,
      // Papel azulado y hojas blancas; de noche, tinta azul en vez de gris.
      surface: isDark ? const Color(0xFF12162E) : const Color(0xFFF1F5FF),
      onSurface: isDark ? const Color(0xFFE8ECFF) : const Color(0xFF1A2257),
      onSurfaceVariant: isDark ? const Color(0xFFB4BCE0) : const Color(0xFF4A5488),
      outlineVariant: isDark ? const Color(0xFF343C69) : const Color(0xFFC6D1F2),
      surfaceContainerLowest: isDark ? const Color(0xFF0D1024) : Colors.white,
      surfaceContainerLow: isDark ? const Color(0xFF1A1F3D) : Colors.white,
      surfaceContainer: isDark ? const Color(0xFF1E2444) : Colors.white,
      surfaceContainerHigh: isDark ? const Color(0xFF252B50) : Colors.white,
      surfaceContainerHighest: isDark ? const Color(0xFF2E355F) : const Color(0xFFE1E9FF),
    );

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: 'Lato',
      brightness: brightness,
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      extensions: [extra],
    );

    final text = _textTheme(base.textTheme, scheme);

    return base.copyWith(
      textTheme: text,
      scaffoldBackgroundColor: scheme.surface,
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 1,
        centerTitle: false,
        // La barra puede ser transparente: el sistema no adivina bien el contraste.
        systemOverlayStyle: (isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
            .copyWith(statusBarColor: Colors.transparent),
        titleTextStyle: text.titleLarge,
      ),
      cardTheme: CardThemeData(
        color: scheme.surfaceContainerLow,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: Radii.mdAll,
          side: BorderSide(color: scheme.outlineVariant, width: 1.5),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surfaceContainerHigh,
        shape: const RoundedRectangleBorder(borderRadius: Radii.xlAll),
        titleTextStyle: text.titleLarge,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.xl)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: const RoundedRectangleBorder(borderRadius: Radii.mdAll),
        backgroundColor: scheme.inverseSurface,
        contentTextStyle: text.bodyMedium?.copyWith(color: scheme.onInverseSurface),
        actionTextColor: scheme.inversePrimary,
        width: 520,
      ),
      tooltipTheme: TooltipThemeData(
        waitDuration: const Duration(milliseconds: 400),
        textStyle: text.labelMedium?.copyWith(color: scheme.onInverseSurface),
        decoration: BoxDecoration(
          color: scheme.inverseSurface,
          borderRadius: Radii.smAll,
        ),
      ),
      sliderTheme: SliderThemeData(
        trackHeight: 4,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 10),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 20),
        activeTrackColor: scheme.primary,
        inactiveTrackColor: scheme.surfaceContainerHighest,
        thumbColor: scheme.primary,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerHighest.withValues(alpha: 0.6),
        border: const OutlineInputBorder(
          borderRadius: Radii.mdAll,
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: Spacing.lg,
          vertical: Spacing.md,
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: scheme.surfaceContainerHigh,
        shape: const RoundedRectangleBorder(borderRadius: Radii.mdAll),
        textStyle: text.bodyLarge,
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant,
        thickness: 1,
        space: 1,
      ),
      chipTheme: ChipThemeData(
        shape: const StadiumBorder(),
        labelStyle: text.labelLarge,
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size.square(Sizes.minTouch),
          shape: const RoundedRectangleBorder(borderRadius: Radii.mdAll),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: extra.marker,
        foregroundColor: extra.onMarker,
        extendedTextStyle: text.titleMedium,
        shape: const RoundedRectangleBorder(borderRadius: Radii.lgAll),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
          // iOS/macOS: transición nativa por defecto.
        },
      ),
    );
  }

  /// Escala tipográfica para tablet: mismos roles de M3, tamaños mínimos
  /// legibles y pesos algo más marcados en títulos.
  static TextTheme _textTheme(TextTheme base, ColorScheme scheme) {
    TextStyle? t(TextStyle? s, double size, FontWeight w, {double? height}) =>
        s?.copyWith(fontSize: size, fontWeight: w, height: height, color: scheme.onSurface);
    // Títulos a mano (Caveat es menuda: pide ~1,4× el tamaño de Lato).
    TextStyle? hand(TextStyle? s, double size) =>
        t(s, size, FontWeight.w700, height: 1.1)?.copyWith(fontFamily: 'Caveat', letterSpacing: 0);
    return base.copyWith(
      displaySmall: hand(base.displaySmall, 48),
      headlineMedium: hand(base.headlineMedium, 42),
      headlineSmall: hand(base.headlineSmall, 34),
      titleLarge: t(base.titleLarge, 20, FontWeight.w600),
      titleMedium: t(base.titleMedium, 16, FontWeight.w600),
      titleSmall: t(base.titleSmall, 14, FontWeight.w600),
      bodyLarge: t(base.bodyLarge, 16, FontWeight.w400, height: 1.4),
      bodyMedium: t(base.bodyMedium, 14, FontWeight.w400, height: 1.4),
      bodySmall: base.bodySmall?.copyWith(
          fontSize: 12.5, color: scheme.onSurfaceVariant),
      labelLarge: t(base.labelLarge, 14, FontWeight.w600),
      labelMedium: t(base.labelMedium, 12.5, FontWeight.w600),
      labelSmall: base.labelSmall?.copyWith(
          fontSize: 12, fontWeight: FontWeight.w600, color: scheme.onSurfaceVariant),
    );
  }
}
