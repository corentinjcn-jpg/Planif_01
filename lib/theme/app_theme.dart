import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Palette « Crimson Noir » : noir bleuté #02060E, rouge cramoisi #C50337,
/// surfaces vitrées discrètes.
class AppColors {
  static const bgTop = Color(0xFF000000);
  static const bgBottom = Color(0xFF58021A);

  static const accent = Color(0xFFC50337); // rouge cramoisi (boutons, sélection)
  static const accentText = Color(0xFFFF4D79); // version claire pour texte/icônes sur fond sombre
  static const accentDeep = Color(0xFF8E0226);
  static const onAccent = Color(0xFFFFFFFF);

  static const text = Color(0xFFF5F5F5);
  static const muted = Color(0xFF9A9A9A);

  static const glassFill = Color(0x0FFFFFFF); // blanc 6 %
  static const glassFillStrong = Color(0x1AFFFFFF); // blanc 10 %
  static const glassBorder = Color(0x1AFFFFFF); // blanc 10 %

  static const sheet = Color(0xFF0B0B0B);
}

const _scheme = ColorScheme(
  brightness: Brightness.dark,
  primary: AppColors.accent,
  onPrimary: AppColors.onAccent,
  primaryContainer: Color(0xFF5A0B22),
  onPrimaryContainer: AppColors.text,
  secondary: AppColors.accentDeep,
  onSecondary: AppColors.onAccent,
  secondaryContainer: Color(0x26FFFFFF),
  onSecondaryContainer: AppColors.text,
  tertiary: Color(0xFFFF8FA8),
  onTertiary: AppColors.onAccent,
  error: Color(0xFFFFB4AB),
  onError: Color(0xFF3A0A0A),
  surface: Colors.black,
  onSurface: AppColors.text,
  onSurfaceVariant: AppColors.muted,
  surfaceContainerHighest: Color(0x1FFFFFFF),
  surfaceContainerHigh: Color(0x1AFFFFFF),
  surfaceContainer: Color(0x14FFFFFF),
  surfaceContainerLow: Color(0x0FFFFFFF),
  outline: AppColors.muted,
  outlineVariant: Color(0x1FFFFFFF),
);

ThemeData buildAppTheme() {
  final base = ThemeData(brightness: Brightness.dark, useMaterial3: true);
  final text = GoogleFonts.manropeTextTheme(base.textTheme).apply(
    bodyColor: AppColors.text,
    displayColor: AppColors.text,
  );

  final glassShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(22),
    side: const BorderSide(color: AppColors.glassBorder),
  );
  final pill = RoundedRectangleBorder(borderRadius: BorderRadius.circular(999));

  return base.copyWith(
    colorScheme: _scheme,
    textTheme: text.copyWith(
      titleLarge: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
      titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
      titleSmall: text.titleSmall
          ?.copyWith(fontWeight: FontWeight.w600, color: AppColors.muted),
    ),
    scaffoldBackgroundColor: Colors.transparent,
    canvasColor: AppColors.sheet,
    splashFactory: NoSplash.splashFactory,
    dividerColor: AppColors.glassBorder,
    dividerTheme: const DividerThemeData(color: AppColors.glassBorder, space: 24),
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: _SoftFade(),
      TargetPlatform.iOS: _SoftFade(),
      TargetPlatform.windows: _SoftFade(),
      TargetPlatform.macOS: _SoftFade(),
      TargetPlatform.linux: _SoftFade(),
    }),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      titleTextStyle: text.titleLarge?.copyWith(fontSize: 24, fontWeight: FontWeight.w700),
    ),
    cardTheme: CardThemeData(
      color: AppColors.glassFill,
      elevation: 0,
      shadowColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      margin: const EdgeInsets.symmetric(vertical: 6),
      shape: glassShape,
    ),
    listTileTheme: const ListTileThemeData(
      iconColor: AppColors.muted,
      textColor: AppColors.text,
    ),
    iconTheme: const IconThemeData(color: AppColors.muted),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.accent,
        foregroundColor: AppColors.onAccent,
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 22),
        shape: pill,
        textStyle: text.labelLarge?.copyWith(fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.text,
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 22),
        side: const BorderSide(color: AppColors.glassBorder),
        backgroundColor: AppColors.glassFill,
        shape: pill,
        textStyle: text.labelLarge?.copyWith(fontWeight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.text,
        shape: pill,
        textStyle: text.labelLarge?.copyWith(fontWeight: FontWeight.w600),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: AppColors.accent,
      foregroundColor: AppColors.onAccent,
      elevation: 0,
      focusElevation: 0,
      hoverElevation: 0,
      highlightElevation: 0,
      shape: pill,
      extendedTextStyle: text.labelLarge?.copyWith(fontWeight: FontWeight.w700),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.glassFill,
      hintStyle: const TextStyle(color: AppColors.muted),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.glassBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.glassBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.accent, width: 1.2),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: AppColors.glassFill,
      selectedColor: const Color(0xFF5A0B22),
      secondarySelectedColor: const Color(0xFF5A0B22),
      side: const BorderSide(color: AppColors.glassBorder),
      shape: pill,
      labelStyle: text.labelLarge?.copyWith(color: AppColors.text),
      secondaryLabelStyle: text.labelLarge?.copyWith(color: AppColors.text),
      checkmarkColor: AppColors.accentText,
      showCheckmark: false,
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        side: const WidgetStatePropertyAll(BorderSide(color: AppColors.glassBorder)),
        shape: WidgetStatePropertyAll(pill),
        backgroundColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected) ? AppColors.accent : AppColors.glassFill),
        foregroundColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected) ? AppColors.onAccent : AppColors.text),
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) =>
          s.contains(WidgetState.selected) ? AppColors.onAccent : AppColors.muted),
      trackColor: WidgetStateProperty.resolveWith((s) =>
          s.contains(WidgetState.selected) ? AppColors.accent : AppColors.glassFillStrong),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    sliderTheme: const SliderThemeData(
      activeTrackColor: AppColors.accent,
      inactiveTrackColor: AppColors.glassFillStrong,
      thumbColor: AppColors.accent,
      valueIndicatorColor: AppColors.accent,
      valueIndicatorTextStyle: TextStyle(color: AppColors.onAccent),
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? AppColors.accent : Colors.transparent),
      checkColor: const WidgetStatePropertyAll(AppColors.onAccent),
      side: const BorderSide(color: AppColors.muted),
    ),
    tabBarTheme: TabBarThemeData(
      dividerColor: Colors.transparent,
      indicatorSize: TabBarIndicatorSize.tab,
      indicator: BoxDecoration(
        color: AppColors.glassFillStrong,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.glassBorder),
      ),
      labelColor: AppColors.text,
      unselectedLabelColor: AppColors.muted,
      labelStyle: text.labelLarge?.copyWith(fontWeight: FontWeight.w700),
      unselectedLabelStyle: text.labelLarge,
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    // Sélecteurs date / heure : fond opaque (sinon ils héritaient des surfaces
    // translucides du thème et devenaient transparents).
    datePickerTheme: DatePickerThemeData(
      backgroundColor: AppColors.sheet,
      surfaceTintColor: Colors.transparent,
      headerBackgroundColor: Colors.transparent,
      headerForegroundColor: AppColors.text,
      shape: glassShape,
      todayBorder: const BorderSide(color: AppColors.accent),
    ),
    timePickerTheme: TimePickerThemeData(
      backgroundColor: AppColors.sheet,
      shape: glassShape,
      dialBackgroundColor: AppColors.glassFillStrong,
      dialHandColor: AppColors.accent,
      hourMinuteColor: WidgetStateColor.resolveWith((s) =>
          s.contains(WidgetState.selected) ? AppColors.accent : AppColors.glassFillStrong),
      dayPeriodColor: WidgetStateColor.resolveWith((s) =>
          s.contains(WidgetState.selected) ? AppColors.accent : Colors.transparent),
      dayPeriodBorderSide: const BorderSide(color: AppColors.glassBorder),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.sheet,
      surfaceTintColor: Colors.transparent,
      shape: glassShape,
      titleTextStyle: text.titleLarge,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.sheet,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: const Color(0xFF1A1A1A),
      contentTextStyle: text.bodyMedium?.copyWith(color: AppColors.text),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: AppColors.sheet,
      surfaceTintColor: Colors.transparent,
      shape: glassShape,
    ),
  );
}

/// Fond de l'appli : rouge sombre en haut et en bas, noir pur au milieu.
class AppBackground extends StatelessWidget {
  const AppBackground({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const Positioned.fill(child: AppGradient()),
        Positioned.fill(child: child),
      ],
    );
  }
}

/// Le dégradé du fond (aussi utilisé derrière les pages qui glissent, pour
/// qu'elles soient pleines et ne laissent plus voir la page d'avant).
class AppGradient extends StatelessWidget {
  const AppGradient({super.key, this.child});
  final Widget? child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            // rouge → noir (haut → milieu), puis noir → rouge (milieu → bas)
            colors: [
              AppColors.bgBottom,
              AppColors.bgTop,
              AppColors.bgTop,
              AppColors.bgBottom,
            ],
            stops: [0, 0.45, 0.55, 1],
          ),
        ),
        child: child,
      );
}

/// Surface sobre (voile blanc très léger + fine bordure), avec un petit
/// effet d'appui quand elle est cliquable.
class Glass extends StatefulWidget {
  const Glass({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 22,
    this.onTap,
    this.selected = false,
    this.blur = false,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final VoidCallback? onTap;
  final bool selected;

  /// Flou de l'arrière-plan : désactivé par défaut car très coûteux (saccades
  /// pendant les transitions) et quasi invisible sur le fond dégradé.
  final bool blur;

  @override
  State<Glass> createState() => _GlassState();
}

class _GlassState extends State<Glass> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(widget.radius);
    final surface = Material(
      color: Colors.transparent,
      child: Ink(
        decoration: BoxDecoration(
          borderRadius: r,
          color: Colors.white.withValues(alpha: widget.selected ? 0.10 : 0.06),
          border: Border.all(
            color: widget.selected
                ? AppColors.accent.withValues(alpha: 0.6)
                : AppColors.glassBorder,
          ),
        ),
        child: InkWell(
          borderRadius: r,
          onTap: widget.onTap,
          child: Padding(padding: widget.padding, child: widget.child),
        ),
      ),
    );
    final box = ClipRRect(
      borderRadius: r,
      child: widget.blur
          ? BackdropFilter(filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14), child: surface)
          : surface,
    );
    if (widget.onTap == null) return box;
    return Listener(
      onPointerDown: (_) => setState(() => _down = true),
      onPointerUp: (_) => setState(() => _down = false),
      onPointerCancel: (_) => setState(() => _down = false),
      child: AnimatedScale(
        scale: _down ? 0.98 : 1,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: box,
      ),
    );
  }
}

class _SoftFade extends PageTransitionsBuilder {
  const _SoftFade();
  @override
  Widget buildTransitions<T>(PageRoute<T> route, BuildContext context,
      Animation<double> animation, Animation<double> secondaryAnimation, Widget child) {
    // La nouvelle page est PLEINE (fond opaque) et glisse par-dessus l'ancienne,
    // qui recule légèrement : plus aucune superposition de textes.
    final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic);
    final behind = CurvedAnimation(
        parent: secondaryAnimation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic);
    return SlideTransition(
      position: Tween(begin: Offset.zero, end: const Offset(-0.18, 0)).animate(behind),
      child: SlideTransition(
        position: Tween(begin: const Offset(1, 0), end: Offset.zero).animate(curved),
        child: RepaintBoundary(child: AppGradient(child: child)),
      ),
    );
  }
}

/// Bouton rond rouge (créer une soirée).
class PlusButton extends StatelessWidget {
  const PlusButton({super.key, required this.size, this.icon = Icons.add_rounded});
  final double size;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.accent,
          boxShadow: [
            BoxShadow(
                color: AppColors.accent.withValues(alpha: 0.45), blurRadius: 18, spreadRadius: 1),
          ],
        ),
        child: Icon(icon, size: size * 0.6, color: Colors.white),
      );
}
