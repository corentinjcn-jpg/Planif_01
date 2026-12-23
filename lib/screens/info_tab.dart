import '../hide_address.dart';
import '../catalog.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../address_api.dart';
import '../suggest_field.dart';
import '../app_state.dart';
import '../cloud/cloud.dart';
import '../invite.dart';
import '../models.dart';
import '../utils.dart';
import '../theme/app_theme.dart';
import '../widgets.dart';
import 'member_profile.dart';

class InfoTab extends StatelessWidget {
  const InfoTab({super.key, required this.party});
  final Party party;

  /// Choisir des amis à inviter : ils reçoivent l'invitation dans leurs notifications.
  void _inviteFriends(BuildContext context) {
    final sent = <String>{};
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: StatefulBuilder(
          builder: (ctx, setSt) {
            final friends = appState.friendsList
                .where((f) => !party.isMember(f.id))
                .toList();
            return ConstrainedBox(
              constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.6),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text('Inviter à « ${party.name} »',
                        style: Theme.of(ctx).textTheme.titleLarge),
                  ),
                ),
                if (friends.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('Tous tes amis sont déjà dans cette soirée.'),
                  )
                else
                  Flexible(
                    child: ListView(shrinkWrap: true, children: [
                      for (final f in friends)
                        ListTile(
                          leading: UserAvatar(id: f.id, name: f.name, radius: 18),
                          title: Text(f.name),
                          trailing: sent.contains(f.id)
                              ? const Icon(Icons.check_rounded)
                              : FilledButton.tonal(
                                  onPressed: () {
                                    appState.sendInvite(f.id, party);
                                    setSt(() => sent.add(f.id));
                                  },
                                  child: const Text('Inviter'),
                                ),
                        ),
                    ]),
                  ),
                const SizedBox(height: 8),
              ]),
            );
          },
        ),
      ),
    );
  }

  Future<String?> _editAddress(BuildContext context) {
    final ctrl = TextEditingController(text: party.address);
    return showDialog<String>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Lieu'),
        content: SizedBox(
          width: 420,
          height: 360,
          child: Align(
            alignment: Alignment.topCenter,
            child: SingleChildScrollView(
              child: SuggestField(
                controller: ctrl,
                label: 'Lieu',
                hint: 'Adresse, ville ou nom du lieu',
                icon: Icons.place_outlined,
                autofocus: true,
                capitalization: TextCapitalization.words,
                debounce: const Duration(milliseconds: 350),
                suggest: _suggestPlaces,
                onPicked: (_) {},
              ),
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d), child: const Text('Annuler')),
          FilledButton(onPressed: () => Navigator.pop(d, ctrl.text.trim()), child: const Text('Enregistrer')),
        ],
      ),
    );
  }

  Future<List<Suggestion>> _suggestPlaces(String q) async {
    final fq = fold(q.trim());
    final past = <String>{
      for (final p in appState.parties)
        if (p.isMember(appState.me.id) && p.address.trim().isNotEmpty) p.address.trim()
    };
    final out = <Suggestion>[
      for (final a in past)
        if (fq.isEmpty || fold(a).contains(fq)) Suggestion(a, icon: Icons.history, subtitle: 'Déjà utilisé'),
    ];
    if (fq.length >= 3) {
      for (final a in await fetchAddresses(q)) {
        if (out.every((s) => fold(s.label) != fold(a))) out.add(Suggestion(a, icon: Icons.place_outlined));
      }
    }
    return out;
  }

  Future<void> _editDate(BuildContext context) async {
    final d = await showDatePicker(context: context, initialDate: party.date, firstDate: DateTime(2020), lastDate: DateTime(2100));
    if (d == null || !context.mounted) return;
    final t = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(party.date));
    if (t == null) return;
    party.date = DateTime(d.year, d.month, d.day, t.hour, t.minute);
    appState.updateParty();
  }

  @override
  Widget build(BuildContext context) {
    final me = appState.me.id;
    final isAdmin = party.isAdmin(me);
    final tt = Theme.of(context).textTheme;
    final people = party.maxPeople == null
        ? '${party.members.length} (illimité)'
        : '${party.members.length} / ${party.maxPeople}';

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // --- Infos essentielles ---
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InkWell(
                  onTap: isAdmin ? () => _editDate(context) : null,
                  child: _line(Icons.event, fmtDate(party.date), tt.titleMedium)),
                InkWell(onTap: isAdmin ? () => _editDate(context) : null, child: _line(Icons.schedule, fmtTime(party.date), tt.titleMedium)),
                InkWell(
                    onTap: isAdmin ? () async {
                      final v = await promptText(context, 'Nombre de personnes (0 = illimité)', initial: '${party.maxPeople ?? 0}');
                      final n = int.tryParse(v ?? '');
                      if (n != null && n >= 0) { party.maxPeople = n == 0 ? null : n; appState.updateParty(); }
                    } : null,
                    child: _line(Icons.people, '$people personne(s)', tt.titleMedium)),
                const SizedBox(height: 4),
                _locationBlock(context, me, tt),
              ],
            ),
          ),
        ),

        // --- Demandes d'adresse (admins) ---
        if (isAdmin && party.locationRequests.isNotEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Demandes d\'adresse', style: tt.titleSmall),
                  for (final id in party.locationRequests.toList())
                    ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(party.nameOf(id)),
                      trailing: FilledButton.tonal(
                        onPressed: () => appState.approveLocation(party, id),
                        child: const Text('Afficher'),
                      ),
                    ),
                ],
              ),
            ),
          ),

        // --- Invitation ---
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Text('Inviter des amis', style: tt.titleSmall),
                const SizedBox(height: 12),
                QrImageView(
                  // vrai lien https : un appareil photo ou WhatsApp l'ouvre, et l'appli rejoint la soirée
                  data: inviteLink(party.code),
                  size: 160,
                  backgroundColor: Colors.white,
                ),
                const SizedBox(height: 8),
                SelectableText('Code : ${party.code}', style: tt.titleMedium),
                const SizedBox(height: 8),
                LayoutBuilder(builder: (context, box) {
                  final size = Size((box.maxWidth - 8) / 2, 48);
                  Widget same(Widget b) => SizedBox.fromSize(size: size, child: b);
                  return Column(children: [
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      same(OutlinedButton.icon(
                      icon: const Icon(Icons.copy),
                      label: const Text('Copier le code'),
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: party.code));
                        snack(context, 'Code copié');
                      },
                    )),
                      if (cloud != null && appState.friendsList.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        same(OutlinedButton.icon(
                        icon: const Icon(Icons.person_add_alt_1_outlined),
                        label: const Text('Inviter un ami'),
                        onPressed: () => _inviteFriends(context),
                      )),
                      ],
                    ]),
                    const SizedBox(height: 8),
                    same(OutlinedButton.icon(
                      icon: const Icon(Icons.link),
                      label: const Text('Copier le lien'),
                      onPressed: () {
                        // lien https cliquable (WhatsApp, SMS…) : ouvre l'appli ou sa version web
                        Clipboard.setData(ClipboardData(
                            text: 'Rejoins ma soirée « ${party.name} » sur Planif : '
                                '${inviteLink(party.code)}\n(code : ${party.code})'));
                        snack(context, 'Lien copié');
                      },
                    )),
                  ]);
                }),
              ],
            ),
          ),
        ),

        // --- Note après la soirée ---
        _RatingCard(party: party),

        // --- Participants ---
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Participants (${party.members.length})', style: tt.titleSmall),
                for (final m in party.members) _memberTile(context, m),
              ],
            ),
          ),
        ),

        // --- Panneau organisateur ---
        if (isAdmin) _organizerPanel(context),

        if (!party.isOrganizer(me))
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: TextButton.icon(
              icon: const Icon(Icons.exit_to_app),
              label: const Text('Quitter la soirée'),
              onPressed: () async {
                if (await confirm(context, 'Quitter « ${party.name} » ?')) {
                  appState.leave(party);
                  if (context.mounted) Navigator.pop(context);
                }
              },
            ),
          ),
      ],
    );
  }

  Widget _line(IconData i, String t, TextStyle? s) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(i, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text(t, style: s, maxLines: 3, overflow: TextOverflow.ellipsis)),
        ]),
      );

  Widget _locationBlock(BuildContext context, String me, TextTheme tt) {
    if (party.canSeeLocation(me)) {
      return InkWell(
          onTap: party.isAdmin(me) ? () async {
            final v = await _editAddress(context);
            if (v != null) { party.address = v; appState.updateParty(); }
          } : null,
          child: _line(Icons.place, party.address.isEmpty ? 'Lieu à définir' : party.address,
              tt.titleMedium));
    }
    final asked = party.locationRequests.contains(me);
    return Row(
      children: [
        const Icon(Icons.lock_outline, size: 20),
        const SizedBox(width: 10),
        Expanded(child: Text('Lieu masqué', style: tt.titleMedium)),
        FilledButton.tonal(
          onPressed: asked
              ? null
              : () {
                  appState.requestLocation(party);
                  snack(context, 'Demande envoyée à l\'organisateur');
                },
          style: FilledButton.styleFrom(textStyle: const TextStyle(fontSize: 14.5)),
          child: Text(asked ? 'Demande envoyée' : 'Demander l\'adresse'),
        ),
      ],
    );
  }

  Widget _memberTile(BuildContext context, Member m) {
    final me = appState.me.id;
    final iAmOrganizer = party.isOrganizer(me);
    final iAmAdmin = party.isAdmin(me);
    final isOrg = party.isOrganizer(m.id);
    final friend = appState.isFriend(m.id);
    final req = appState.requestWith(m.id);
    final sentPending = req != null && req.pending && req.from == me;
    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      onTap: () => showMemberProfile(context, party, m.id),
      leading: UserAvatar(id: m.id, name: m.shownName, radius: 16),
      title: Row(children: [
        Flexible(
            child: Text(m.id == me ? '${m.shownName} (toi)' : m.shownName,
                overflow: TextOverflow.ellipsis)),
        if (friend) ...[
          const SizedBox(width: 6),
          Icon(Icons.people_alt_rounded, size: 15, color: Theme.of(context).colorScheme.tertiary),
        ],
      ]),
      subtitle: isOrg ? const Text('Organisateur') : (m.isAdmin ? const Text('Admin') : null),
      trailing: m.id == me
          ? null
          : Row(mainAxisSize: MainAxisSize.min, children: [
              // ajout direct aux amis depuis la liste
              if (!friend && sentPending)
                const Tooltip(
                  message: 'Demande envoyée',
                  child: Padding(
                    padding: EdgeInsets.all(8),
                    child: Icon(Icons.hourglass_top_rounded, size: 18),
                  ),
                ),
              if (!friend && !sentPending)
                IconButton(
                  tooltip: 'Demander en ami',
                  icon: const Icon(Icons.person_add_alt_1_rounded, size: 20),
                  onPressed: () async {
                    final msg = await appState.requestFriend(m.id, m.name);
                    if (context.mounted) snack(context, msg);
                  },
                ),
              if (iAmAdmin && !isOrg) _adminMenu(context, m, iAmOrganizer),
            ]),
    );
  }

  Widget _adminMenu(BuildContext context, Member m, bool iAmOrganizer) {
    return PopupMenuButton<String>(
              onSelected: (v) async {
                if (v == 'admin') appState.toggleAdmin(party, m);
                if (v == 'kick' && await confirm(context, 'Retirer ${m.shownName} ?')) {
                  appState.kick(party, m);
                }
              },
              itemBuilder: (_) => [
                if (iAmOrganizer)
                  PopupMenuItem(
                      value: 'admin',
                      child: Text(m.isAdmin ? 'Retirer admin' : 'Nommer admin')),
                const PopupMenuItem(value: 'kick', child: Text('Retirer de la soirée')),
              ],
            );
  }

  Widget _organizerPanel(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Contrôle de l\'organisateur', style: tt.titleSmall),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Soirée publique'),
              value: party.visibility == PartyVisibility.public,
              onChanged: (v) {
                party.visibility = v ? PartyVisibility.public : PartyVisibility.private;
                appState.updateParty();
              },
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Masquer l\'adresse'),
              subtitle: party.isLocationHidden && party.hiddenUntil != null
                  ? Text('Masquée jusqu\'au ${fmtDateTime(party.hiddenUntil!)}')
                  : null,
              value: party.isLocationHidden,
              onChanged: (v) async {
                DateTime? until;
                if (v) {
                  final choice = await askHideAddress(context);
                  if (choice == null) return;
                  until = choice.until;
                }
                party.locationHidden = v;
                party.hiddenUntil = until;
                appState.updateParty();
              },
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Nombre de personnes illimité'),
              value: party.maxPeople == null,
              onChanged: (v) {
                party.maxPeople = v ? null : (party.members.length < 2 ? 2 : party.members.length + 5);
                appState.updateParty();
              },
            ),
            if (party.maxPeople != null)
              Slider(
                value: party.maxPeople!.clamp(2, 100).toDouble(),
                min: 2,
                max: 100,
                divisions: 98,
                label: '${party.maxPeople} max',
                onChanged: (v) {
                  party.maxPeople = v.round();
                  appState.updateParty();
                },
              ),
            const Divider(),
            PlaylistSettings(
              mode: party.playlistMode,
              threshold: party.thresholdVotes,
              visible: party.playlistVisible,
              onMode: (m) {
                party.playlistMode = m;
                appState.updateParty();
              },
              onThreshold: (t) {
                party.thresholdVotes = t;
                appState.updateParty();
              },
              onVisible: (v) {
                party.playlistVisible = v;
                appState.updateParty();
              },
            ),
            if (party.isOrganizer(appState.me.id)) ...[
              const Divider(),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
                  icon: const Icon(Icons.delete_forever_outlined),
                  label: const Text('Supprimer la soirée'),
                  onPressed: () async {
                    final ok = await confirm(
                        context,
                        'Supprimer « ${party.name} » pour tout le monde ?\n\n'
                        'Les messages ET les photos de la soirée seront supprimés '
                        'définitivement.');
                    if (!ok || !context.mounted) return;
                    final nav = Navigator.of(context);
                    await appState.deleteParty(party);
                    nav.pop();
                  },
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _RatingCard extends StatefulWidget {
  const _RatingCard({required this.party});
  final Party party;
  @override
  State<_RatingCard> createState() => _RatingCardState();
}

class _RatingCardState extends State<_RatingCard> {
  int _stars = 0;
  final _comment = TextEditingController();

  @override
  Widget build(BuildContext context) {
    final party = widget.party;
    final tt = Theme.of(context).textTheme;
    final mine = party.ratings[appState.me.id];
    final avg = party.averageRating;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Note de la soirée', style: tt.titleSmall),
            if (avg != null)
              Text('Moyenne : ${avg.toStringAsFixed(1)}/5 (${party.ratings.length} avis)'),
            const SizedBox(height: 6),
            if (!party.isPast)
              const Text('Tu pourras noter la soirée une fois terminée.')
            else if (mine != null)
              Text('Ta note : ${'⭐' * mine.stars}${mine.comment.isEmpty ? '' : '\n« ${mine.comment} »'}')
            else ...[
              Row(
                children: [
                  for (var i = 1; i <= 5; i++)
                    IconButton(
                      onPressed: () => setState(() => _stars = i),
                      icon: Icon(i <= _stars ? Icons.star : Icons.star_border),
                    ),
                ],
              ),
              TextField(
                controller: _comment,
                decoration: const InputDecoration(
                    hintText: 'Un avis (facultatif)', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: _stars == 0
                    ? null
                    : () => appState.rate(party, _stars, _comment.text.trim()),
                child: const Text('Envoyer ma note'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
