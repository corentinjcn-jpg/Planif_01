import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../app_state.dart';
import '../cloud/cloud.dart';
import '../widgets.dart';
import '../theme/app_theme.dart';
import '../theme/motion.dart';
import '../utils.dart';
import 'albums_screen.dart';

/// Mes amis, les demandes reçues à traiter, et l'historique des demandes
/// (avec le nom de la personne et « acceptée » / « refusée »).
class FriendsSection extends StatelessWidget {
  const FriendsSection({super.key});

  @override
  Widget build(BuildContext context) {
    // écoute appState elle-même : un `const FriendsSection()` ne serait jamais reconstruit
    return ListenableBuilder(listenable: appState, builder: (context, _) => _content(context));
  }

  Widget _avatar(TextTheme tt, String id, String name, {bool first = false}) => Container(
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
              color: Colors.white.withValues(alpha: first ? 0.5 : 0.15), width: 1.5),
        ),
        child: UserAvatar(id: id, name: name, radius: 18),
      );

  Widget _label(TextTheme tt, String t) => Padding(
        padding: const EdgeInsets.only(top: 6, bottom: 8),
        child: Text(t, style: tt.titleSmall),
      );

  Widget _content(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final received = appState.pendingReceived;
    final friends = appState.friendsList;

    // Historique : mes demandes envoyées + celles reçues auxquelles j'ai répondu
    final history = <({String name, String label, IconData icon, bool wait, int time, dynamic req})>[];
    for (final r in appState.requests) {
      if (r.from == appState.me.id) {
        history.add((
          name: r.toName,
          label: r.pending ? 'En attente' : (r.accepted ? 'Acceptée' : 'Refusée'),
          icon: r.pending
              ? Icons.hourglass_top_rounded
              : (r.accepted ? Icons.check_circle_rounded : Icons.cancel_rounded),
          wait: r.pending,
          time: r.answeredAt ?? r.at,
          req: r,
        ));
      } else if (!r.pending) {
        history.add((
          name: r.fromName,
          label: r.accepted ? 'Tu as accepté' : 'Tu as refusé',
          icon: r.accepted ? Icons.check_circle_rounded : Icons.cancel_rounded,
          wait: false,
          time: r.answeredAt ?? r.at,
          req: null,
        ));
      }
    }
    history.sort((x, y) => y.time.compareTo(x.time));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Ami(e)s', style: tt.titleMedium?.copyWith(fontSize: 18)),
        const SizedBox(height: 10),

        if (received.isNotEmpty) ...[
          _label(tt, 'Demandes reçues'),
          for (final r in received)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(children: [
                _avatar(tt, r.from, r.fromName),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(r.fromName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: tt.titleSmall?.copyWith(color: AppColors.text)),
                ),
                IconButton(
                  tooltip: 'Accepter',
                  icon: const Icon(Icons.check_circle_rounded, color: Colors.greenAccent),
                  onPressed: () => appState.acceptRequest(r),
                ),
                IconButton(
                  tooltip: 'Refuser',
                  icon: const Icon(Icons.cancel_rounded),
                  onPressed: () => appState.declineRequest(r),
                ),
              ]),
            ),
          const SizedBox(height: 4),
        ],

        if (friends.isEmpty)
          Text(
              'Pas encore d\'ami. Touche un participant dans une soirée pour lui envoyer une demande.',
              style: tt.bodySmall?.copyWith(color: AppColors.muted)),
        for (var i = 0; i < friends.length; i++)
          InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => showFriendSheet(context, friends[i].id, friends[i].realName),
            child: Padding(
            padding: const EdgeInsets.only(bottom: 10, top: 2),
            child: Row(children: [
              _avatar(tt, friends[i].id, friends[i].name, first: i == 0),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(friends[i].name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: tt.titleSmall?.copyWith(color: AppColors.text)),
                    Text(
                        friends[i].common == 0
                            ? 'Ami(e)'
                            : '${friends[i].common} soirée${friends[i].common > 1 ? 's' : ''} en commun',
                        style: tt.bodySmall?.copyWith(color: AppColors.muted)),
                  ],
                ),
              ),
              const Icon(Icons.more_horiz_rounded, size: 20),
            ]),
          ),
          ),

        if (history.isNotEmpty) ...[
          const SizedBox(height: 6),
          _label(tt, 'Demandes'),
          for (final h in history.take(10))
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(children: [
                Icon(h.icon,
                    size: 18,
                    color: h.label == 'Acceptée' || h.label == 'Tu as accepté'
                        ? Colors.greenAccent
                        : AppColors.muted),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(h.name,
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: tt.bodyMedium),
                ),
                Text(h.label, style: tt.bodySmall?.copyWith(color: AppColors.muted)),
                if (h.wait)
                  IconButton(
                    tooltip: 'Annuler la demande',
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.close_rounded, size: 18),
                    onPressed: () => appState.cancelRequest(h.req as FriendRequest),
                  ),
              ]),
            ),
        ],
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
          Text('Album', style: tt.titleMedium?.copyWith(fontSize: 21.5)),
          const SizedBox(height: 6),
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
    // photos de mes soirées tirées au hasard à chaque lancement (placeholders s'il n'y en a pas)
    return ListenableBuilder(listenable: appState, builder: (context, _) => _collage());
  }

  Widget _collage() {
    final thumbs = appState.albumThumbs;
    return LayoutBuilder(builder: (context, box) {
      final w = box.maxWidth, h = box.maxHeight;
      Widget photo(double l, double t, double pw, double ph, double angle, int seed) =>
          Positioned(
            left: l * w,
            top: t * h,
            width: pw * w,
            height: ph * h,
            child: Transform.rotate(
                angle: angle,
                child: PhotoTile(seed, bytes: seed < thumbs.length ? thumbs[seed] : null)),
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
  const PhotoTile(this.seed, {super.key, this.radius = 9, this.bytes});
  final double radius;

  /// Vraie photo (miniature). Sans elle : vignette décorative.
  final Uint8List? bytes;
  final int seed;

  @override
  Widget build(BuildContext context) {
    if (bytes != null) {
      return Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(color: Colors.white.withValues(alpha: 0.30)),
          boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 8, offset: Offset(0, 3))],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: Image.memory(bytes!, fit: BoxFit.cover, gaplessPlayback: true),
        ),
      );
    }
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


/// Fiche d'un ami depuis le profil : renommer (le surnom s'affiche dans les discussions) ou retirer.
Future<void> showFriendSheet(BuildContext context, String id, String realName) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _FriendSheet(id: id, realName: realName),
  );
}

class _FriendSheet extends StatelessWidget {
  const _FriendSheet({required this.id, required this.realName});
  final String id;
  final String realName;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final nick = appState.nicknameOf(id);
        final shown = nick.isEmpty ? realName : nick;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 4, 24, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                UserAvatar(id: id, name: shown, radius: 38),
                const SizedBox(height: 14),
                Text(shown,
                    textAlign: TextAlign.center,
                    style: tt.titleLarge?.copyWith(fontSize: 24, fontWeight: FontWeight.w800)),
                if (nick.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text('Nom d\'origine : $realName',
                        style: tt.bodySmall?.copyWith(color: AppColors.muted)),
                  ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    icon: const Icon(Icons.edit_rounded),
                    label: const Text('Renommer'),
                    onPressed: () async {
                      final n = await promptText(context, 'Renommer $realName',
                          initial: nick, hint: 'Surnom (vide = nom d\'origine)');
                      if (n != null) appState.renameFriend(id, n);
                    },
                  ),
                ),
                const SizedBox(height: 6),
                TextButton.icon(
                  icon: const Icon(Icons.person_remove_alt_1_rounded, size: 20),
                  label: const Text('Retirer des amis'),
                  onPressed: () async {
                    if (await confirm(context, 'Retirer $shown de tes amis ?')) {
                      await appState.removeFriend(id);
                      if (context.mounted) Navigator.pop(context);
                    }
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
