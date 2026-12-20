import 'package:flutter/material.dart';
import 'theme/app_theme.dart';
import 'theme/motion.dart';

/// Marque de l'app : uniquement le logo, dans un rond blanc.
/// Un appui fait un très léger « pop » (purement esthétique, ne fait rien d'autre).
class PlanifBrand extends StatelessWidget {
  const PlanifBrand({super.key, this.height = 52});

  /// Diamètre du rond.
  final double height;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Planif',
      child: ExcludeSemantics(
        child: LogoPop(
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
      ),
    );
  }
}
