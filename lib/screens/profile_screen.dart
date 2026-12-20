import 'package:flutter/material.dart';
import '../app_state.dart';
import '../cloud/cloud.dart';
import '../config.dart';
import '../theme/app_theme.dart';
import '../utils.dart';
import '../widgets.dart';
import 'archive_screen.dart';
import 'home_sections.dart';

class ProfileView extends StatelessWidget {
  const ProfileView({super.key});

  /// L'écran écoute appState : après une déconnexion / connexion il se met à jour tout seul
  /// (avant, la `const ProfileView()` n'était jamais reconstruite → la déconnexion « ne marchait pas »).
  @override
  Widget build(BuildContext context) =>
      ListenableBuilder(listenable: appState, builder: (context, _) => _content(context));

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
                child: CircleAvatar(
                  radius: 38,
                  backgroundColor: AppColors.glassFillStrong,
                  child: Text(initials(appState.me.name),
                      style: tt.headlineMedium?.copyWith(color: AppColors.text)),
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
          for (final h in history) Padding(padding: const EdgeInsets.symmetric(vertical: 2), child: Text(h)),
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
