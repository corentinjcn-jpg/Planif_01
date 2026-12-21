import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'party_themes.dart';
import 'theme_art.dart';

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

ColorScheme _schemeFor(PartyPalette pal, {bool photo = false}) => ColorScheme(
  brightness: Brightness.dark,
  primary: pal.accent,
  onPrimary: AppColors.onAccent,
  primaryContainer: pal.container,
  onPrimaryContainer: AppColors.text,
  secondary: pal.accentDeep,
  onSecondary: AppColors.onAccent,
  secondaryContainer: const Color(0x26FFFFFF),
  onSecondaryContainer: AppColors.text,
  tertiary: pal.accentText,
  onTertiary: AppColors.onAccent,
  error: const Color(0xFFFFB4AB),
  onError: const Color(0xFF3A0A0A),
  surface: Colors.black,
  onSurface: AppColors.text,
  onSurfaceVariant: AppColors.muted,
  // sur une image de fond : surfaces sombres et opaques à moitié, pour que tout reste lisible
  surfaceContainerHighest:
      photo ? Color.alphaBlend(const Color(0x1AFFFFFF), pal.cardFill) : const Color(0x1FFFFFFF),
  surfaceContainerHigh:
      photo ? Color.alphaBlend(const Color(0x14FFFFFF), pal.cardFill) : const Color(0x1AFFFFFF),
  surfaceContainer: photo ? pal.cardFill : const Color(0x14FFFFFF),
  surfaceContainerLow: photo ? pal.cardFill : const Color(0x0FFFFFFF),
  outline: AppColors.muted,
  outlineVariant: const Color(0x1FFFFFFF),
);

/// [palette] : thème graphique d'une soirée (null = thème d'origine de l'appli).
ThemeData buildAppTheme([PartyPalette? palette]) {
  final pal = palette ?? kPartyThemes[0];
  final photo = palette != null; // thème de soirée (style complet)
  final fill = photo ? pal.cardFill : AppColors.glassFill;
  final base = ThemeData(brightness: Brightness.dark, useMaterial3: true);
  final text = GoogleFonts.manropeTextTheme(base.textTheme).apply(
    bodyColor: AppColors.text,
    displayColor: AppColors.text,
  );

  final glassShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(photo ? pal.cardRadius : 22),
    side: BorderSide(color: photo ? pal.border : AppColors.glassBorder),
  );
  final pill =
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(photo ? pal.buttonRadius : 999));

  return base.copyWith(
    colorScheme: _schemeFor(pal, photo: photo),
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
      color: fill,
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
        backgroundColor: pal.accent,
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
        backgroundColor: photo ? pal.cardFill : AppColors.glassFill,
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
      backgroundColor: pal.accent,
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
      fillColor: photo ? pal.cardFill : AppColors.glassFill,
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
        borderSide: BorderSide(color: pal.accent, width: 1.2),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: photo ? pal.cardFill : AppColors.glassFill,
      selectedColor: pal.container,
      secondarySelectedColor: pal.container,
      side: const BorderSide(color: AppColors.glassBorder),
      shape: pill,
      labelStyle: text.labelLarge?.copyWith(color: AppColors.text),
      secondaryLabelStyle: text.labelLarge?.copyWith(color: AppColors.text),
      checkmarkColor: pal.accentText,
      showCheckmark: false,
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        side: const WidgetStatePropertyAll(BorderSide(color: AppColors.glassBorder)),
        shape: WidgetStatePropertyAll(pill),
        backgroundColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected) ? pal.accent : AppColors.glassFill),
        foregroundColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected) ? AppColors.onAccent : AppColors.text),
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) =>
          s.contains(WidgetState.selected) ? AppColors.onAccent : AppColors.muted),
      trackColor: WidgetStateProperty.resolveWith((s) =>
          s.contains(WidgetState.selected) ? pal.accent : AppColors.glassFillStrong),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: pal.accent,
      inactiveTrackColor: AppColors.glassFillStrong,
      thumbColor: pal.accent,
      valueIndicatorColor: pal.accent,
      valueIndicatorTextStyle: TextStyle(color: AppColors.onAccent),
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? pal.accent : Colors.transparent),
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
      todayBorder: BorderSide(color: pal.accent),
    ),
    timePickerTheme: TimePickerThemeData(
      backgroundColor: AppColors.sheet,
      shape: glassShape,
      dialBackgroundColor: AppColors.glassFillStrong,
      dialHandColor: pal.accent,
      hourMinuteColor: WidgetStateColor.resolveWith((s) =>
          s.contains(WidgetState.selected) ? pal.accent : AppColors.glassFillStrong),
      dayPeriodColor: WidgetStateColor.resolveWith((s) =>
          s.contains(WidgetState.selected) ? pal.accent : Colors.transparent),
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
  const AppGradient({super.key, this.child, this.palette});
  final Widget? child;

  /// Thème graphique d'une soirée (null = fond d'origine).
  final PartyPalette? palette;

  @override
  Widget build(BuildContext context) {
    final edge = palette?.bgEdge ?? AppColors.bgBottom;
    final center = palette?.bgCenter ?? AppColors.bgTop;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          // couleur → noir (haut → milieu), puis noir → couleur (milieu → bas)
          colors: [edge, center, center, edge],
          stops: const [0, 0.45, 0.55, 1],
        ),
      ),
      child: child,
    );
  }
}

/// Surface sobre (voile blanc très léger + fine bordure), avec un petit
/// effet d'appui quand elle est cliquable.
class Glass extends StatefulWidget {
  const Glass({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius,
    this.onTap,
    this.selected = false,
    this.blur = false,
    this.palette,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;

  /// Thème d'une soirée : la carte prend son style (fond, bordure, arrondi) et son dessin.
  /// Sans ce paramètre, la carte reprend le style du thème de la page où elle se trouve.
  final PartyPalette? palette;
  final double? radius;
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
    final pal = widget.palette ?? PartyLook.maybeOf(context);
    final r = BorderRadius.circular(widget.radius ?? pal?.cardRadius ?? 22);
    final cs = Theme.of(context).colorScheme;
    final Color fill = pal == null
        ? (widget.selected ? cs.surfaceContainerHigh : cs.surfaceContainerLow)
        : (widget.selected
            ? Color.alphaBlend(const Color(0x1AFFFFFF), pal.cardFill)
            : pal.cardFill);
    final Color border = pal == null
        ? (widget.selected ? cs.primary.withValues(alpha: 0.6) : AppColors.glassBorder)
        : (widget.selected ? pal.accentText : pal.border);

    Widget content = InkWell(
      borderRadius: r,
      onTap: widget.onTap,
      child: Padding(padding: widget.padding, child: widget.child),
    );
    if (widget.palette != null) {
      // carte de l'accueil : le dessin du thème en fond, adouci pour que le texte reste lisible
      content = Stack(children: [
        Positioned.fill(child: IgnorePointer(child: ThemeArt(widget.palette!, strength: 0.85))),
        const Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [Color(0x66000000), Color(0x1A000000)],
                ),
              ),
            ),
          ),
        ),
        content,
      ]);
    }
    final surface = Material(
      color: Colors.transparent,
      child: Ink(
        decoration: BoxDecoration(
          borderRadius: r,
          color: fill,
          border: Border.all(color: border),
        ),
        child: content,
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


final Map<int, ThemeData> _themeCache = {};

/// Thème Material d'une palette de soirée (mis en cache : la construction est coûteuse).
ThemeData themeForPalette(PartyPalette p) => _themeCache.putIfAbsent(p.id, () => buildAppTheme(p));

/// Style du thème de la soirée affiché, pour que les cartes (Glass) de la page en prennent
/// le fond, la bordure et l'arrondi.
class PartyLook extends InheritedWidget {
  const PartyLook({super.key, required this.palette, required super.child});
  final PartyPalette palette;

  static PartyPalette? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PartyLook>()?.palette;

  @override
  bool updateShouldNotify(PartyLook old) => old.palette.id != palette.id;
}

/// Habille une page avec le thème d'une soirée : couleurs, boutons, cartes, onglets et
/// dessin de fond (formes vectorielles du thème) avec un voile léger pour la lisibilité.
class PartyThemed extends StatelessWidget {
  const PartyThemed({super.key, required this.palette, required this.child});
  final PartyPalette palette;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: themeForPalette(palette),
      child: PartyLook(
        palette: palette,
        child: Stack(
          children: [
            Positioned.fill(child: ThemeArt(palette)),
            // voile : un peu plus sombre en haut (titre) et en bas, pour que tout reste lisible
            const Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0x66000000), Color(0x1A000000), Color(0x59000000)],
                    ),
                  ),
                ),
              ),
            ),
            Positioned.fill(child: child),
          ],
        ),
      ),
    );
  }
}
