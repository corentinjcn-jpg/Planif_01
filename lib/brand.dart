import 'package:flutter/material.dart';
import 'theme/app_theme.dart';
import 'theme/motion.dart';

/// Marque de l'app : le logo dans un rond blanc, en haut à gauche.
/// Un appui fait un léger « pop » et ouvre l'onglet des notifications ([onTap]).
/// [badge] = nombre de notifications non vues : un chiffre blanc dans un rond rouge
/// (rien du tout quand il vaut 0).
class PlanifBrand extends StatelessWidget {
  const PlanifBrand({super.key, this.height = 52, this.onTap, this.badge = 0});

  /// Diamètre du rond.
  final double height;
  final VoidCallback? onTap;
  final int badge;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: onTap != null,
      label: badge > 0 ? 'Notifications, $badge nouvelle${badge > 1 ? 's' : ''}' : 'Notifications',
      child: ExcludeSemantics(
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            LogoPop(
              onTap: onTap,
              child: Container(
                width: height,
                height: height,
                padding: EdgeInsets.all(height * 0.12),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.accent.withValues(alpha: 0.35),
                      blurRadius: 18,
                      spreadRadius: -2,
                    ),
                  ],
                ),
                child: ClipOval(
                  child: Image.asset('assets/logo_transparent.png', fit: BoxFit.contain),
                ),
              ),
            ),
            if (badge > 0)
              Positioned(
                top: -4,
                right: -4,
                child: IgnorePointer(child: CountBadge(badge)),
              ),
          ],
        ),
      ),
    );
  }
}

/// Petit rond rouge avec le nombre en blanc (« 9+ » au-delà de 9).
class CountBadge extends StatelessWidget {
  const CountBadge(this.count, {super.key});
  final int count;

  @override
  Widget build(BuildContext context) {
    return Center(widthFactor: 1, heightFactor: 1, child: Container(
      height: 20,
      constraints: const BoxConstraints(minWidth: 20),
      padding: const EdgeInsets.symmetric(horizontal: 5),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: const Color(0xFFE5173F),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: Colors.black, width: 2),
      ),
      child: Text(
        count > 9 ? '9+' : '$count',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w800,
          height: 1.1,
        ),
      ),
    ));
  }
}
