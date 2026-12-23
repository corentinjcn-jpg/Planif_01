import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../app_state.dart';
import '../cloud/cloud.dart';
import '../config.dart';
import '../profile_photo.dart';
import '../theme/app_theme.dart';
import '../utils.dart';
import '../widgets.dart';
import 'admin_card.dart';
import 'archive_screen.dart';
import 'home_sections.dart';

class ProfileView extends StatelessWidget {
  const ProfileView({super.key});

  /// L'écran écoute appState : après une déconnexion / connexion il se met à jour tout seul
  /// (avant, la `const ProfileView()` n'était jamais reconstruite → la déconnexion « ne marchait pas »).
  @override
  Widget build(BuildContext context) =>
      ListenableBuilder(listenable: appState, builder: (context, _) => _content(context));

  /// Photo de profil : choisir dans la galerie, prendre une photo ou retirer.
  Future<void> _changePhoto(BuildContext context) async {
    if (!await requireSignIn(context) || !context.mounted) return;
    final hasPhoto = appState.avatarOf(appState.me.id) != null;
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: const Text('Choisir une photo'),
            onTap: () => Navigator.pop(ctx, 'pick'),
          ),
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined),
            title: const Text('Prendre une photo'),
            onTap: () => Navigator.pop(ctx, 'camera'),
          ),
          if (hasPhoto)
            ListTile(
              leading: const Icon(Icons.delete_outline_rounded),
              title: const Text('Retirer ma photo'),
              onTap: () => Navigator.pop(ctx, 'remove'),
            ),
          const SizedBox(height: 8),
        ]),
      ),
    );
    if (action == null) return;
    if (action == 'remove') {
      await appState.setMyPhoto(null);
      return;
    }
    try {
      final bytes =
          await pickProfilePhoto(action == 'camera' ? ImageSource.camera : ImageSource.gallery);
      if (bytes == null) return;
      await appState.setMyPhoto(bytes);
      if (context.mounted) snack(context, 'Photo de profil mise à jour.');
    } catch (e) {
      if (context.mounted) snack(context, 'Impossible de charger cette photo.');
    }
  }

  Widget _content(BuildContext context) {
    final me = appState.me.id;
    final tt = Theme.of(context).textTheme;
    final parties = appState.myParties;
    final past = parties.where((p) => p.isPast).length;

    // Historique de ce que j'ai ramené
    final history = <String>[];
    for (final p in parties) {
      for (final it in p.items) {
        final n = it.brought[me] ?? 0;
        if (n > 0) history.add('${it.emoji} ${it.name} ×$n — ${p.name} (${fmtDate(p.date)})');
      }
    }
    final given = [for (final p in parties) if (p.ratings[me] != null) '${p.name} : ${'⭐' * p.ratings[me]!.stars}'];

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 130),
      children: [
        Center(
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white.withValues(alpha: 0.35), width: 1.5),
                ),
                child: GestureDetector(
                  onTap: () => _changePhoto(context),
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      UserAvatar(id: appState.me.id, name: appState.me.name, radius: 38),
                      // petit appareil photo : on peut changer sa photo de profil
                      Positioned(
                        right: -2,
                        bottom: -2,
                        child: Container(
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            color: AppColors.accent,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.black, width: 2),
                          ),
                          child: const Icon(Icons.photo_camera_rounded,
                              size: 14, color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () async {
                  final n = await promptText(context, 'Ton prénom',
                      initial: appState.me.name == 'Moi' ? '' : appState.me.name,
                      hint: 'Comment les autres te voient');
                  if (n != null && n.isNotEmpty) appState.setMyName(n);
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Text(appState.me.name, style: tt.titleLarge),
                    const SizedBox(width: 6),
                    const Icon(Icons.edit_outlined, size: 16, color: AppColors.muted),
                  ]),
                ),
              ),
            ],
          ),
        ),
        if (kUseFirebase) ...[
          const SizedBox(height: 20),
          const _AccountCard(),
          if (appState.signedIn && appState.email.toLowerCase() == kAdminEmail) ...[
            const SizedBox(height: 14),
            const AdminCard(),
          ],
        ],
        const SizedBox(height: 20),
        const Glass(child: SizedBox(width: double.infinity, child: FriendsSection())),
        const SizedBox(height: 14),
        const ArchiveTile(),
        const SizedBox(height: 20),
        Text('Ce que les autres voient', style: tt.titleSmall),
        Card(
          child: Column(children: [
            SwitchListTile(
          title: const Text('Nombre de soirées'),
          value: appState.showPartyCount,
          onChanged: (v) => appState.setPrivacy(count: v),
        ),
            SwitchListTile(
          title: const Text('Ce que j\'ai ramené'),
          value: appState.showBrought,
          onChanged: (v) => appState.setPrivacy(brought: v),
        ),
            SwitchListTile(
          title: const Text('Mes notes de soirées'),
          value: appState.showRatings,
          onChanged: (v) => appState.setPrivacy(ratings: v),
        ),
          ]),
        ),
        const SizedBox(height: 8),
        if (appState.showPartyCount)
          ListTile(
            leading: const Icon(Icons.celebration),
            title: Text('${parties.length} soirée(s) · $past terminée(s)'),
          ),
        if (appState.showBrought) ...[
          Text('Historique de ce que j\'ai ramené', style: tt.titleSmall),
          if (history.isEmpty) const Padding(padding: EdgeInsets.all(8), child: Text('Rien pour le moment.')),
          _BroughtHistory(history),
          const SizedBox(height: 12),
        ],
        if (appState.showRatings) ...[
          Text('Mes notes', style: tt.titleSmall),
          if (given.isEmpty) const Padding(padding: EdgeInsets.all(8), child: Text('Aucune note donnée.')),
          for (final g in given) Padding(padding: const EdgeInsets.symmetric(vertical: 2), child: Text(g)),
        ],
      ],
    );
  }
}


/// Connexion / déconnexion du compte Google.
class _AccountCard extends StatefulWidget {
  const _AccountCard();
  @override
  State<_AccountCard> createState() => _AccountCardState();
}

class _AccountCardState extends State<_AccountCard> {
  bool _busy = false;

  Future<void> _signIn() async {
    setState(() => _busy = true);
    await signInFlow(context);
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _signOut() async {
    final ok = await confirm(
        context,
        'Te déconnecter ?\n\nTes soirées restent enregistrées sur ton compte Google : '
        'tu les retrouveras en te reconnectant. Tu peux aussi te connecter avec un autre compte.');
    if (!ok) return;
    try {
      await signOutGoogle();
    } catch (e) {
      if (mounted) snack(context, 'Déconnexion impossible : $e');
      return;
    }
    // on n'attend pas l'événement de Firebase : l'appli oublie tout de suite le compte
    appState.detachCloud();
    if (mounted) snack(context, 'Tu es déconnecté(e).');
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) => _card(context, tt),
    );
  }

  Widget _card(BuildContext context, TextTheme tt) {
    final signedIn = appState.signedIn;
    return Glass(
      child: SizedBox(
        width: double.infinity,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(signedIn ? Icons.verified_user_outlined : Icons.account_circle_outlined,
                color: AppColors.accentText),
            const SizedBox(width: 10),
            Text(signedIn ? 'Compte Google' : 'Connecte-toi', style: tt.titleMedium),
          ]),
          const SizedBox(height: 6),
          Text(
            signedIn
                ? appState.email
                : 'Connecte-toi avec Google pour créer ou rejoindre des soirées et les retrouver '
                    'à chaque ouverture.',
            style: tt.bodySmall?.copyWith(color: AppColors.muted),
          ),
          const SizedBox(height: 12),
          if (signedIn)
            OutlinedButton.icon(
              onPressed: _signOut,
              icon: const Icon(Icons.logout_rounded, size: 18),
              label: const Text('Se déconnecter / changer de compte'),
            )
          else
            FilledButton.icon(
              onPressed: _busy ? null : _signIn,
              icon: _busy
                  ? const SizedBox(
                      width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.login_rounded, size: 18),
              label: const Text('Se connecter avec Google'),
            ),
        ]),
      ),
    );
  }
}

/// Historique de ce que j'ai ramené : quelques lignes, puis « Voir plus » affiche tout.
class _BroughtHistory extends StatefulWidget {
  const _BroughtHistory(this.items);
  final List<String> items;
  @override
  State<_BroughtHistory> createState() => _BroughtHistoryState();
}

class _BroughtHistoryState extends State<_BroughtHistory> {
  static const _few = 4;
  bool _all = false;

  @override
  Widget build(BuildContext context) {
    final items = widget.items;
    final shown = _all ? items : items.take(_few).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final h in shown)
          Padding(padding: const EdgeInsets.symmetric(vertical: 2), child: Text(h)),
        if (items.length > _few)
          TextButton(
            onPressed: () => setState(() => _all = !_all),
            child: Text(_all ? 'Voir moins' : 'Voir plus (${items.length - _few})'),
          ),
      ],
    );
  }
}
