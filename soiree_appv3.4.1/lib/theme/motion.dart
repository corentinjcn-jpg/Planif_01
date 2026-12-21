import 'package:flutter/material.dart';

/// Apparition douce : fondu + légère montée, décalée selon [index]
/// (les éléments d'une liste arrivent l'un après l'autre).
class Reveal extends StatelessWidget {
  const Reveal({super.key, required this.child, this.index = 0});
  final Widget child;
  final int index;

  @override
  Widget build(BuildContext context) {
    final i = index.clamp(0, 6);
    final total = 380 + i * 90;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: total),
      curve: Interval(i * 90 / total, 1, curve: Curves.easeOutCubic),
      builder: (context, v, child) => Opacity(
        opacity: v,
        child: Transform.translate(offset: Offset(0, (1 - v) * 20), child: child),
      ),
      child: RepaintBoundary(child: child),
    );
  }
}

/// Changement de contenu « fondu enchaîné SANS superposition » : l'ancien
/// contenu disparaît dans la première moitié de l'animation, le nouveau
/// apparaît dans la seconde (avec un léger glissement). Les deux ne sont donc
/// jamais visibles en même temps, même quand les pages sont transparentes.
class FadeThroughSwitcher extends StatelessWidget {
  const FadeThroughSwitcher({
    super.key,
    required this.stateKey,
    required this.child,
    this.duration = const Duration(milliseconds: 420),
    this.slide = Offset.zero,
    this.expand = true,
  });

  /// Valeur qui change quand le contenu change (ex. l'onglet actif).
  final Object stateKey;
  final Widget child;
  final Duration duration;

  /// Décalage de départ du nouveau contenu (le suivant sort à l'opposé).
  final Offset slide;

  /// true : le contenu remplit la place disponible (pages). false : il garde sa taille (titres).
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final key = ValueKey<Object>(stateKey);
    return AnimatedSwitcher(
      duration: duration,
      reverseDuration: duration,
      layoutBuilder: (current, previous) => Stack(
        alignment: Alignment.center,
        fit: expand ? StackFit.expand : StackFit.loose,
        children: [...previous, if (current != null) current],
      ),
      transitionBuilder: (c, anim) {
        final incoming = c.key == key;
        final fade = CurvedAnimation(
            parent: anim, curve: const Interval(0.5, 1, curve: Curves.easeOut));
        final move = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
        final begin = incoming ? slide : -slide;
        return IgnorePointer(
          ignoring: !incoming,
          child: FadeTransition(
            opacity: fade,
            child: SlideTransition(
              position: Tween<Offset>(begin: begin, end: Offset.zero).animate(move),
              child: c,
            ),
          ),
        );
      },
      child: KeyedSubtree(key: key, child: RepaintBoundary(child: child)),
    );
  }
}

/// Logo qui fait un très léger « pop » satisfaisant quand on le touche.
/// Purement décoratif : ne fait rien d'autre.
class LogoPop extends StatefulWidget {
  const LogoPop({super.key, required this.child, this.onTap});
  final Widget child;

  /// Appelé en plus du petit « pop » (ex. ouvrir les notifications).
  final VoidCallback? onTap;
  @override
  State<LogoPop> createState() => _LogoPopState();
}

class _LogoPopState extends State<LogoPop> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 520));

  static final _scale = TweenSequence<double>([
    TweenSequenceItem(
        tween: Tween(begin: 1.0, end: 1.09).chain(CurveTween(curve: Curves.easeOutCubic)),
        weight: 30),
    TweenSequenceItem(
        tween: Tween(begin: 1.09, end: 1.0).chain(CurveTween(curve: Curves.elasticOut)),
        weight: 70),
  ]);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          _c.forward(from: 0);
          widget.onTap?.call();
        },
        child: ScaleTransition(scale: _scale.animate(_c), child: widget.child),
      );
}

/// Léger effet « appui » (le contenu rétrécit un instant au toucher).
class Pressable extends StatefulWidget {
  const Pressable({super.key, required this.child, this.onTap, this.scale = 0.94});
  final Widget child;
  final VoidCallback? onTap;
  final double scale;
  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;
  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _down = true),
        onTapUp: (_) => setState(() => _down = false),
        onTapCancel: () => setState(() => _down = false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _down ? widget.scale : 1,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
          child: widget.child,
        ),
      );
}
