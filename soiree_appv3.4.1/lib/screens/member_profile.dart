import 'package:flutter/material.dart';
import '../app_state.dart';
import '../models.dart';
import '../theme/app_theme.dart';
import '../theme/motion.dart';
import '../utils.dart';
import '../widgets.dart';

/// Fiche d'un participant : ajouter aux amis, renommer, retirer.
Future<void> showMemberProfile(BuildContext context, Party party, String memberId) {
  Member? m;
  for (final x in party.members) {
    if (x.id == memberId) m = x;
  }
  if (m == null) return Future.value();
  final member = m;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _ProfileSheet(party: party, member: member),
  );
}

class _ProfileSheet extends StatelessWidget {
  const _ProfileSheet({required this.party, required this.member});
  final Party party;
  final Member member;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final isMe = member.id == appState.me.id;
        final friend = appState.isFriend(member.id);
        final renamed = member.shownName != member.name;
        final role = party.isOrganizer(member.id)
            ? 'Organisateur'
            : (member.isAdmin ? 'Admin' : 'Participant');
        final common = appState.parties
            .where((q) => q.isMember(appState.me.id) && q.isMember(member.id))
            .length;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 4, 24, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                UserAvatar(id: member.id, name: member.shownName, radius: 38),
                const SizedBox(height: 14),
                Text(isMe ? '${member.shownName} (toi)' : member.shownName,
                    textAlign: TextAlign.center,
                    style: tt.titleLarge?.copyWith(fontSize: 24, fontWeight: FontWeight.w800)),
                if (renamed)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text('Nom d\'origine : ${member.name}',
                        style: tt.bodySmall?.copyWith(color: AppColors.muted)),
                  ),
                const SizedBox(height: 6),
                Text(
                  isMe
                      ? role
                      : '$role · $common soirée${common > 1 ? 's' : ''} en commun',
                  style: tt.bodyMedium?.copyWith(color: AppColors.muted),
                ),
                if (!isMe) ...[
                  const SizedBox(height: 22),
                  ..._friendActions(context, friend),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  /// Boutons d'amitié selon l'état : ami, demande envoyée, demande reçue, ou rien.
  List<Widget> _friendActions(BuildContext context, bool friend) {
    final req = appState.requestWith(member.id);
    final me = appState.me.id;

    if (friend) {
      return [
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            icon: const Icon(Icons.edit_rounded),
            label: const Text('Renommer'),
            onPressed: () async {
              final n = await promptText(context, 'Renommer ${member.name}',
                  initial: appState.nicknameOf(member.id),
                  hint: 'Surnom (vide = nom d\'origine)');
              if (n != null) appState.renameFriend(member.id, n);
            },
          ),
        ),
        const SizedBox(height: 4),
        TextButton.icon(
          icon: const Icon(Icons.person_remove_alt_1_rounded, size: 20),
          label: const Text('Retirer des amis'),
          onPressed: () async {
            if (await confirm(context, 'Retirer ${member.shownName} de tes amis ?')) {
              appState.removeFriend(member.id);
            }
          },
        ),
      ];
    }

    if (req != null && req.pending && req.from == me) {
      return [
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            icon: const Icon(Icons.hourglass_top_rounded),
            label: const Text('Demande envoyée'),
            onPressed: null,
          ),
        ),
        const SizedBox(height: 4),
        TextButton(
          onPressed: () => appState.cancelRequest(req),
          child: const Text('Annuler la demande'),
        ),
      ];
    }

    if (req != null && req.pending && req.to == me) {
      return [
        Text('${member.name} t\'a demandé en ami.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.muted)),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
            child: FilledButton(
              onPressed: () => appState.acceptRequest(req),
              child: const Text('Accepter'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: OutlinedButton(
              onPressed: () => appState.declineRequest(req),
              child: const Text('Refuser'),
            ),
          ),
        ]),
      ];
    }

    return [
      SizedBox(
        width: double.infinity,
        child: Pressable(
          child: FilledButton.icon(
            icon: const Icon(Icons.person_add_alt_1_rounded),
            label: const Text('Demander en ami'),
            onPressed: () async {
              final msg = await appState.requestFriend(member.id, member.name);
              if (context.mounted) snack(context, msg);
            },
          ),
        ),
      ),
    ];
  }
}
