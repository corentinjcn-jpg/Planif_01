import 'package:flutter/material.dart';
import '../app_state.dart';
import '../inbox.dart';
import '../models.dart';
import 'party_screen.dart';
import '../theme/app_theme.dart';
import '../utils.dart';
import '../widgets.dart';

/// Onglet des notifications (ouvert en touchant le logo, en haut à gauche).
/// À l'ouverture, la pastille rouge disparaît ; la liste reste complète.
Future<void> showNotificationsSheet(BuildContext context) {
  final f = showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => const _NotificationsSheet(),
  );
  appState.markInboxSeen();
  return f;
}

class _NotificationsSheet extends StatelessWidget {
  const _NotificationsSheet();

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final maxH = MediaQuery.of(context).size.height * 0.7;
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxH),
        child: ListenableBuilder(
          listenable: appState,
          builder: (context, _) {
            final items = appState.inbox;
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 12, 12),
                  child: Row(children: [
                    Expanded(child: Text('Notifications', style: tt.titleLarge?.copyWith(fontSize: 24))),
                    if (items.any((n) =>
                        n.kind != InboxKind.chat &&
                        !(n.kind == InboxKind.friendRequest && n.request!.pending)))
                      TextButton(
                          onPressed: appState.dismissAllInbox, child: const Text('Tout effacer')),
                  ]),
                ),
                if (items.isEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
                    child: Center(
                      child: Text('Pas de notification',
                          style: tt.bodyMedium?.copyWith(color: AppColors.muted)),
                    ),
                  )
                else
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                      itemCount: items.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (_, i) => _Tile(items[i]),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile(this.item);
  final InboxItem item;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final r = item.request;
    final isRequest = item.kind == InboxKind.friendRequest;
    final pendingRequest = isRequest && r!.pending;

    // qui / quoi
    final String name;
    final String text;
    final String avatarId;
    switch (item.kind) {
      case InboxKind.friendRequest:
        name = r!.fromName;
        avatarId = r.from;
        text = r.pending
            ? 'veut devenir ton ami(e)'
            : (r.accepted ? 'Tu as accepté sa demande' : 'Tu as refusé sa demande');
      case InboxKind.friendAnswer:
        name = r!.toName;
        avatarId = r.to;
        text = r.accepted ? 'a accepté ta demande d\'ami' : 'a refusé ta demande d\'ami';
      case InboxKind.partyInvite:
        name = item.invite!.fromName;
        avatarId = item.invite!.from;
        text = 't\'invite à « ${item.invite!.partyName} »';
      case InboxKind.chat:
        name = item.party!.name;
        avatarId = '';
        text = unreadLabel(item.unread);
    }

    Widget leading = item.kind == InboxKind.chat
        ? const CircleAvatar(radius: 20, child: Icon(Icons.chat_bubble_outline_rounded, size: 20))
        : UserAvatar(id: avatarId, name: name, radius: 20);

    final canDelete = item.kind != InboxKind.chat && !pendingRequest;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: appState.isUnread(item) ? AppColors.glassFillStrong : AppColors.glassFill,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.glassBorder),
      ),
      child: InkWell(
        // un message : on ouvre le chat de la soirée
        onTap: item.kind == InboxKind.chat
            ? () {
                Navigator.pop(context);
                Navigator.push(context,
                    MaterialPageRoute(builder: (_) => PartyScreen(party: item.party!)));
              }
            : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              leading,
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text.rich(TextSpan(children: [
                      TextSpan(text: name, style: const TextStyle(fontWeight: FontWeight.w800)),
                      TextSpan(text: item.kind == InboxKind.chat ? ' · $text' : ' $text'),
                    ])),
                    if (item.kind != InboxKind.chat) ...[
                      const SizedBox(height: 2),
                      Text(fmtDateTime(item.date),
                          style: tt.bodySmall?.copyWith(color: AppColors.muted)),
                    ],
                  ],
                ),
              ),
              if (canDelete)
                IconButton(
                  tooltip: 'Effacer',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.close_rounded, size: 20),
                  onPressed: () => appState.dismissInbox(item),
                ),
            ]),
            if (pendingRequest) ...[
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
                    onPressed: () => appState.acceptRequest(r!),
                    child: const Text('Accepter'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(minimumSize: const Size(0, 40)),
                    onPressed: () => appState.declineRequest(r!),
                    child: const Text('Refuser'),
                  ),
                ),
              ]),
            ],
            if (item.kind == InboxKind.partyInvite) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
                  onPressed: () async {
                    // pris avant l'attente : la ligne disparaît dès que l'invitation est acceptée
                    final nav = Navigator.of(context);
                    final messenger = ScaffoldMessenger.of(context);
                    final sheet = ModalRoute.of(context);
                    final code = item.invite!.code;
                    final err = await appState.acceptInvite(item.invite!);
                    if (err != null) {
                      messenger.showSnackBar(SnackBar(content: Text(err)));
                      return;
                    }
                    final m = appState.parties.where((p) => p.code == code);
                    if (m.isEmpty) return;
                    if (sheet != null && sheet.isActive) nav.removeRoute(sheet);
                    nav.push(MaterialPageRoute(builder: (_) => PartyScreen(party: m.first, welcome: true)));
                  },
                  child: const Text('Rejoindre la soirée'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
