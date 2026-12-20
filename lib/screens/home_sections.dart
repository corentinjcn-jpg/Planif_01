import 'package:flutter/material.dart';
import '../app_state.dart';
import '../theme/app_theme.dart';
import '../theme/motion.dart';
import '../utils.dart';
import 'albums_screen.dart';

/// Les 3 amis avec qui j'ai fait le plus de soirées (sans cadre).
class FriendsSection extends StatelessWidget {
  const FriendsSection({super.key});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final friends = appState.topFriends;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Ami(e)s', style: tt.titleMedium?.copyWith(fontSize: 18)),
        const SizedBox(height: 10),
        if (friends.isEmpty)
          Text('Rejoins des soirées pour voir tes amis ici.',
              style: tt.bodySmall?.copyWith(color: AppColors.muted)),
        for (var i = 0; i < friends.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(children: [
              Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                      color: Colors.white.withValues(alpha: i == 0 ? 0.5 : 0.15), width: 1.5),
                ),
                child: CircleAvatar(
                  radius: 18,
                  backgroundColor: AppColors.glassFillStrong,
                  child: Text(initials(friends[i].member.shownName),
                      style: tt.titleSmall?.copyWith(color: AppColors.text)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(friends[i].member.shownName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: tt.titleSmall?.copyWith(color: AppColors.text)),
                    Text('${friends[i].count} soirée${friends[i].count > 1 ? 's' : ''}',
                        style: tt.bodySmall?.copyWith(color: AppColors.muted)),
                  ],
                ),
              ),
            ]),
          ),
      ],
    );
  }
}

/// Accès aux albums : titre + collage de photos penché, centré, sans cadre.
class AlbumSection extends StatelessWidget {
  const AlbumSection({super.key});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Pressable(
      scale: 0.97,
      onTap: () => Navigator.push(
          context, MaterialPageRoute(builder: (_) => const AlbumsScreen())),
      child: Column(
        children: [
          Text('Album', style: tt.titleMedium?.copyWith(fontSize: 22)),
          const SizedBox(height: 12),
          const Expanded(child: PhotoCollage()),
        ],
      ),
    );
  }
}

/// Collage de vignettes superposées et légèrement penchées sur une plaque
/// de verre (en attendant les vraies photos).
class PhotoCollage extends StatelessWidget {
  const PhotoCollage({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      final w = box.maxWidth, h = box.maxHeight;
      Widget photo(double l, double t, double pw, double ph, double angle, int seed) =>
          Positioned(
            left: l * w,
            top: t * h,
            width: pw * w,
            height: ph * h,
            child: Transform.rotate(angle: angle, child: PhotoTile(seed)),
          );
      return Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: Transform.rotate(
              angle: 0.10,
              child: Container(
                margin: const EdgeInsets.fromLTRB(10, 6, 2, 2),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  color: Colors.white.withValues(alpha: 0.07),
                  border: Border.all(color: AppColors.glassBorder),
                ),
              ),
            ),
          ),
          photo(0.02, 0.06, 0.48, 0.40, -0.05, 0),
          photo(0.52, 0.00, 0.44, 0.36, 0.04, 1),
          photo(0.04, 0.54, 0.34, 0.38, 0.03, 2),
          photo(0.30, 0.40, 0.66, 0.54, -0.02, 3),
        ],
      );
    });
  }
}

/// Vignette de photo factice (dégradé rouge « lumières de scène »).
class PhotoTile extends StatelessWidget {
  const PhotoTile(this.seed, {super.key, this.radius = 9});
  final double radius;
  final int seed;

  @override
  Widget build(BuildContext context) {
    const all = [
      Alignment(-0.5, -0.6),
      Alignment(0.6, -0.3),
      Alignment(-0.2, 0.5),
      Alignment(0.3, -0.7),
      Alignment(-0.7, 0.3),
      Alignment(0.5, 0.6),
    ];
    final spots = all[seed % all.length];
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
        boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 8, offset: Offset(0, 3))],
        gradient: RadialGradient(
          center: spots,
          radius: 1.1,
          colors: [
            AppColors.accent.withValues(alpha: 0.85),
            AppColors.accentDeep,
            Colors.black,
          ],
          stops: const [0, 0.45, 1],
        ),
      ),
      child: Center(
        child: Icon(Icons.nightlife_rounded,
            size: 20, color: Colors.white.withValues(alpha: 0.35)),
      ),
    );
  }
}
