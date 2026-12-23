import 'dart:math';
import 'package:flutter/material.dart';
import '../app_state.dart';
import '../config.dart';
import '../models.dart';
import '../theme/app_theme.dart';
import '../theme/motion.dart';
import '../utils.dart';
import '../widgets.dart';
import 'home_sections.dart';
import 'party_screen.dart';

/// Photo de couverture d'une soirée archivée :
/// photo phare si elle a été choisie, sinon une photo au hasard de la soirée
/// (toujours la même pour une soirée donnée), sinon une simple icône.
class PartyCover extends StatelessWidget {
  const PartyCover(this.party, {super.key, this.radius = 20});
  final Party party;
  final double radius;

  static int? coverIndex(Party p) {
    if (p.coverPhotoIndex != null) return p.coverPhotoIndex;
    if (p.photoCount > 0) return Random(p.id.hashCode).nextInt(p.photoCount);
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final thumb = party.coverThumb;
    if (thumb != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Image.memory(thumb,
            fit: BoxFit.cover,
            width: double.infinity,
            height: double.infinity,
            gaplessPlayback: true),
      );
    }
    final idx = kUseFirebase ? null : coverIndex(party);
    if (idx == null) {
      return Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF2A1520), Color(0xFF0B0B0B)],
          ),
        ),
        child: Center(
          child: Icon(party.surprise ? Icons.cake_rounded : Icons.celebration_rounded,
              size: 56, color: Colors.white.withValues(alpha: 0.4)),
        ),
      );
    }
    // même graine que la visionneuse de l'album : c'est bien la même « photo »
    return PhotoTile(idx + party.name.length, radius: radius);
  }
}

/// Ligne « Archive » dans le profil.
class ArchiveTile extends StatelessWidget {
  const ArchiveTile({super.key});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final n = appState.archivedParties.length;
    return Glass(
      onTap: () => Navigator.push(
          context, MaterialPageRoute(builder: (_) => const ArchiveScreen())),
      child: Row(children: [
        const Icon(Icons.inventory_2_outlined, color: AppColors.text),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Archive', style: tt.titleMedium?.copyWith(fontSize: 18)),
              Text(n == 0 ? 'Aucune soirée archivée' : '$n soirée${n > 1 ? 's' : ''} · ta collection',
                  style: tt.bodySmall?.copyWith(color: AppColors.muted)),
            ],
          ),
        ),
        const Icon(Icons.chevron_right_rounded),
      ]),
    );
  }
}

/// La collection : une carte par soirée archivée.
class ArchiveScreen extends StatelessWidget {
  const ArchiveScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final list = appState.archivedParties;
        return Scaffold(
          appBar: AppBar(title: const Text('Archive')),
          body: list.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: Text(
                        'Pas encore de soirée archivée.\nElles arrivent ici 7 jours après la soirée, ou quand tu les archives.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.muted)),
                  ),
                )
              : GridView.builder(
                  padding: const EdgeInsets.fromLTRB(18, 10, 18, 40),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 18,
                    crossAxisSpacing: 16,
                    childAspectRatio: 0.72,
                  ),
                  itemCount: list.length,
                  itemBuilder: (context, i) => Reveal(
                    index: i,
                    child: _CollectionCard(party: list[i], index: i),
                  ),
                ),
        );
      },
    );
  }
}

class _CollectionCard extends StatelessWidget {
  const _CollectionCard({required this.party, required this.index});
  final Party party;
  final int index;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final avg = party.averageRating;
    return Transform.rotate(
      angle: (index.isEven ? -1 : 1) * 0.012,
      child: Pressable(
        onTap: () => showArchiveStats(context, party),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: Colors.white.withValues(alpha: 0.22), width: 1.5),
            boxShadow: [
              BoxShadow(
                  color: AppColors.accent.withValues(alpha: 0.18),
                  blurRadius: 18,
                  offset: const Offset(0, 6)),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Stack(
              fit: StackFit.expand,
              children: [
                PartyCover(party, radius: 0),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.center,
                      end: Alignment.bottomCenter,
                      colors: [Colors.transparent, Color(0xDD000000)],
                    ),
                  ),
                ),
                if (party.coverPhotoIndex != null || party.coverThumb != null)
                  const Positioned(
                      top: 10,
                      right: 10,
                      child: Icon(Icons.star_rounded, color: Colors.white, size: 22)),
                if (avg != null)
                  Positioned(
                    top: 10,
                    left: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                          color: Colors.black54, borderRadius: BorderRadius.circular(99)),
                      child: Text('★ ${avg.toStringAsFixed(1)}',
                          style: tt.labelSmall?.copyWith(
                              color: Colors.white, fontWeight: FontWeight.w700)),
                    ),
                  ),
                Positioned(
                  left: 12,
                  right: 12,
                  bottom: 12,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('${party.name} · ${party.nameOf(party.organizerId)}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: tt.titleMedium?.copyWith(fontSize: 16, color: Colors.white)),
                      const SizedBox(height: 2),
                      Text(fmtDate(party.date),
                          style: tt.bodySmall?.copyWith(color: Colors.white70)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Statistiques de la soirée (feuille qui monte quand on touche une carte).
void showArchiveStats(BuildContext context, Party party) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.sheet,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (sheetCtx) {
      final tt = Theme.of(sheetCtx).textTheme;
      final me = appState.me.id;
      final avg = party.averageRating;
      final brought = party.items.fold<int>(0, (a, it) => a + (it.brought[me] ?? 0));
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                        color: Colors.white24, borderRadius: BorderRadius.circular(4))),
              ),
              const SizedBox(height: 16),
              SizedBox(height: 170, width: double.infinity, child: PartyCover(party, radius: 20)),
              const SizedBox(height: 16),
              Text(party.name, style: tt.titleLarge?.copyWith(fontSize: 24)),
              const SizedBox(height: 2),
              Text(
                  '${fmtDate(party.date)}${party.address.isEmpty ? '' : ' · ${party.address}'}',
                  style: tt.bodyMedium?.copyWith(color: AppColors.muted)),
              const SizedBox(height: 16),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 2.0,
                children: [
                  _Stat(Icons.star_rounded, avg == null ? '–' : '${avg.toStringAsFixed(1)} / 5',
                      avg == null ? 'Pas de note' : 'Note · ${party.ratings.length} avis'),
                  _Stat(Icons.group_rounded, '${party.members.length}', 'Personnes'),
                  _Stat(Icons.photo_library_outlined, '${party.photoCount}', 'Photos'),
                  _Stat(Icons.shopping_bag_outlined, '$brought', 'Articles ramenés'),
                ],
              ),
              const SizedBox(height: 18),
              Row(children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.pop(sheetCtx);
                      Navigator.push(context,
                          MaterialPageRoute(builder: (_) => PartyScreen(party: party)));
                    },
                    child: const Text('Ouvrir'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: () {
                      appState.unarchive(party);
                      Navigator.pop(sheetCtx);
                      snack(context, '« ${party.name} » est de retour sur l\'accueil');
                    },
                    child: const Text('Désarchiver'),
                  ),
                ),
              ]),
            ],
          ),
        ),
      );
    },
  );
}

class _Stat extends StatelessWidget {
  const _Stat(this.icon, this.value, this.label);
  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.glassFill,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.glassBorder),
      ),
      child: Row(children: [
        Icon(icon, color: AppColors.accentText),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: tt.titleMedium?.copyWith(fontSize: 18)),
              Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: tt.bodySmall?.copyWith(color: AppColors.muted)),
            ],
          ),
        ),
      ]),
    );
  }
}
