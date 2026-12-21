import 'package:flutter/material.dart';
import 'app_state.dart';
import 'cloud/cloud.dart';
import 'config.dart';
import 'brand.dart';
import 'models.dart';
import 'utils.dart';
import 'screens/party_screen.dart';
import 'theme/app_theme.dart';
import 'theme/party_themes.dart';

/// Petite boîte de dialogue pour saisir un texte. Retourne null si annulé.
Future<String?> promptText(BuildContext context, String title,
    {String initial = '', String hint = ''}) {
  final c = TextEditingController(text: initial);
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: TextField(
        controller: c,
        autofocus: true,
        decoration: InputDecoration(hintText: hint),
        onSubmitted: (v) => Navigator.pop(ctx, v.trim()),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annuler')),
        FilledButton(
            onPressed: () => Navigator.pop(ctx, c.text.trim()), child: const Text('OK')),
      ],
    ),
  );
}

Future<bool> confirm(BuildContext context, String message) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Confirmer')),
      ],
    ),
  );
  return r ?? false;
}

/// Confirmation avant d'archiver : l'archivage ne concerne que moi.
Future<bool> confirmArchive(BuildContext context, Party party) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      icon: const Icon(Icons.inventory_2_outlined),
      title: Text('Archiver « ${party.name} » ?'),
      content: const Text(
          'Tu gardes les photos de la soirée.\n'
          'Les messages, eux, sont supprimés une semaine après la soirée.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Archiver')),
      ],
    ),
  );
  return r ?? false;
}

/// Lance la connexion Google. Retourne true si on est connecté ensuite.
Future<bool> signInFlow(BuildContext context) async {
  final err = await signInWithGoogle();
  if (err != null && context.mounted) snack(context, err);
  // l'état de connexion arrive une fraction de seconde après la réponse de Google
  for (var i = 0; i < 30 && !appState.signedIn; i++) {
    await Future<void>.delayed(const Duration(milliseconds: 100));
  }
  return appState.signedIn;
}

/// À appeler avant une action qui a besoin d'un compte (créer / rejoindre une soirée).
/// Sans Firebase, ou déjà connecté : true tout de suite. Sinon propose la connexion Google.
Future<bool> requireSignIn(BuildContext context) async {
  if (!kUseFirebase || appState.signedIn) return true;
  final go = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      icon: const Icon(Icons.account_circle_outlined),
      title: const Text('Connecte-toi'),
      content: const Text(
          'Pour créer ou rejoindre une soirée, connecte-toi avec ton compte Google. '
          'Tu retrouveras tes soirées à chaque fois que tu ouvres l\'appli.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Plus tard')),
        FilledButton.icon(
          onPressed: () => Navigator.pop(ctx, true),
          icon: const Icon(Icons.login_rounded),
          label: const Text('Continuer avec Google'),
        ),
      ],
    ),
  );
  if (go != true || !context.mounted) return false;
  return signInFlow(context);
}

void snack(BuildContext context, String msg) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(msg)));
}

/// Carte de soirée avec les infos essentielles bien visibles.
class PartyCard extends StatelessWidget {
  const PartyCard({super.key, required this.party, required this.meId});
  final Party party;
  final String meId;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final people = party.maxPeople == null
        ? '${party.members.length} · illimité'
        : '${party.members.length}/${party.maxPeople}';
    final canSee = party.isMember(meId) ? party.canSeeLocation(meId) : !party.locationHidden;
    final place = canSee
        ? (party.address.isEmpty ? 'Lieu à définir' : party.address)
        : 'Lieu masqué';

    final pal = paletteOf(party.themeId);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Glass(
        palette: pal,
        onTap: () => Navigator.push(
            context, MaterialPageRoute(builder: (_) => PartyScreen(party: party))),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(party.name, style: tt.titleMedium?.copyWith(fontSize: 18))),
                if (appState.unreadChat(party) > 0)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: CountBadge(appState.unreadChat(party)),
                  ),
                if (party.surprise) const _Badge('Surprise'),
                if (party.visibility == PartyVisibility.public) const _Badge('Publique'),
                if (party.isPast) const _Badge('Terminée'),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 18,
              runSpacing: 6,
              children: [
                _Info(Icons.calendar_today_outlined, fmtDateTime(party.date)),
                _Info(Icons.group_outlined, people),
              ],
            ),
            const SizedBox(height: 6),
            // adresse sur sa propre ligne : elle ne déborde plus du cadre
            _Info(canSee ? Icons.place_outlined : Icons.lock_outline, place),
            if (party.averageRating != null) ...[
              const SizedBox(height: 10),
              Row(children: [
                const Icon(Icons.star_rounded, size: 16, color: AppColors.text),
                const SizedBox(width: 4),
                Text('${party.averageRating!.toStringAsFixed(1)}/5',
                    style: tt.bodySmall?.copyWith(color: AppColors.muted)),
              ]),
            ],
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(this.text);
  final String text;
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(left: 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.glassBorder),
      ),
      child: Text(text,
          style: Theme.of(context)
              .textTheme
              .labelSmall
              ?.copyWith(color: AppColors.text, fontWeight: FontWeight.w700)),
    );
  }
}

class _Info extends StatelessWidget {
  const _Info(this.icon, this.text);
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: AppColors.muted),
          const SizedBox(width: 6),
          Flexible(
              child: Text(text,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: AppColors.text.withValues(alpha: 0.85)))),
        ],
      );
}

/// Réglage de la playlist (mode d'ajout, seuil, visibilité), réutilisé à
/// la création du groupe et dans le panneau organisateur.
class PlaylistSettings extends StatelessWidget {
  const PlaylistSettings({
    super.key,
    required this.mode,
    required this.threshold,
    required this.visible,
    required this.onMode,
    required this.onThreshold,
    required this.onVisible,
  });
  final PlaylistMode mode;
  final int threshold;
  final bool visible;
  final ValueChanged<PlaylistMode> onMode;
  final ValueChanged<int> onThreshold;
  final ValueChanged<bool> onVisible;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Comment les musiques entrent dans la playlist ?'),
        const SizedBox(height: 8),
        SegmentedButton<PlaylistMode>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: PlaylistMode.direct, label: Text('Direct')),
            ButtonSegment(value: PlaylistMode.threshold, label: Text('Votes')),
            ButtonSegment(value: PlaylistMode.organizer, label: Text('Orga')),
          ],
          selected: {mode},
          onSelectionChanged: (s) => onMode(s.first),
        ),
        const SizedBox(height: 4),
        Text(
          switch (mode) {
            PlaylistMode.direct => 'Chaque titre proposé est ajouté tout de suite.',
            PlaylistMode.threshold =>
              'Un titre est ajouté automatiquement à partir de $threshold vote(s) « oui ».',
            PlaylistMode.organizer => 'L\'organisateur (ou un admin) accepte chaque titre.',
          },
          style: Theme.of(context).textTheme.bodySmall,
        ),
        if (mode == PlaylistMode.threshold)
          Slider(
            value: threshold.toDouble(),
            min: 1,
            max: 30,
            divisions: 29,
            label: '$threshold',
            onChanged: (v) => onThreshold(v.round()),
          ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Playlist visible par tout le monde'),
          subtitle: const Text('Sinon, seuls les admins la voient'),
          value: visible,
          onChanged: onVisible,
        ),
      ],
    );
  }
}


/// Rond avec la photo de profil de [id], ou son initiale s'il n'en a pas.
class UserAvatar extends StatelessWidget {
  const UserAvatar({super.key, required this.id, required this.name, this.radius = 18});
  final String id;
  final String name;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final b = appState.avatarOf(id);
        return CircleAvatar(
          radius: radius,
          backgroundColor: AppColors.glassFillStrong,
          backgroundImage: b == null ? null : MemoryImage(b),
          child: b != null
              ? null
              : Text(initials(name),
                  style: TextStyle(
                      color: AppColors.text,
                      fontWeight: FontWeight.w700,
                      fontSize: radius * 0.85)),
        );
      },
    );
  }
}
