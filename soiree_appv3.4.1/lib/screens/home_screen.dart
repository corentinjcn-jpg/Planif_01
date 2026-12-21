import 'package:flutter/material.dart';
import '../brand.dart';
import '../app_state.dart';
import '../models.dart';
import '../theme/app_theme.dart';
import '../theme/motion.dart';
import '../widgets.dart';
import 'create_party_screen.dart';
import 'home_sections.dart';
import 'join_screen.dart';
import 'party_screen.dart';
import 'notifications_sheet.dart';
import 'profile_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0; // 0 = accueil, 1 = rechercher / rejoindre, 2 = profil
  int _dir = 1; // sens de la dernière navigation (1 = vers la droite)

  static const _titles = ['Mes soirées', 'Rejoindre', 'Profil'];

  bool _joiningFromLink = false;

  @override
  void initState() {
    super.initState();
    appState.addListener(_checkInviteLink);
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkInviteLink());
  }

  @override
  void dispose() {
    appState.removeListener(_checkInviteLink);
    super.dispose();
  }

  /// Un lien d'invitation a été ouvert : on rejoint la soirée (connexion proposée si besoin).
  Future<void> _checkInviteLink() async {
    final code = appState.pendingJoinCode;
    if (code == null || _joiningFromLink || !mounted) return;
    _joiningFromLink = true;
    appState.pendingJoinCode = null;
    try {
      // au lancement, Firebase met un instant à restaurer la connexion
      for (var i = 0; i < 30 && !appState.signedIn; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
      if (!mounted || !await requireSignIn(context) || !mounted) return;
      final already = appState.parties.where((p) => p.code == code && p.isMember(appState.me.id));
      if (already.isNotEmpty) {
        Navigator.push(context, MaterialPageRoute(builder: (_) => PartyScreen(party: already.first)));
        return;
      }
      final err = await appState.joinByCodeRemote(code);
      if (!mounted) return;
      if (err != null) {
        snack(context, err);
        return;
      }
      final matches = appState.parties.where((p) => p.code == code);
      if (matches.isNotEmpty) {
        Navigator.push(context,
            MaterialPageRoute(builder: (_) => PartyScreen(party: matches.first, welcome: true)));
      }
    } finally {
      _joiningFromLink = false;
    }
  }

  void _go(int i) {
    if (i == _tab) return;
    setState(() {
      _dir = i > _tab ? 1 : -1;
      _tab = i;
    });
  }

  Future<void> _create() async {
    if (!await requireSignIn(context) || !mounted) return;
    Navigator.push(context, MaterialPageRoute(builder: (_) => const CreatePartyScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final home = _tab == 0;
        return Scaffold(
          extendBody: true,
          appBar: AppBar(
            toolbarHeight: 108,
            automaticallyImplyLeading: false,
            // Logo dans un rond blanc, en haut à gauche
            flexibleSpace: SafeArea(
              child: Align(
                alignment: Alignment.topLeft,
                child: Padding(
                  padding: const EdgeInsets.only(left: 16, top: 10),
                  // un appui sur le logo ouvre les notifications ; pastille rouge = non vues
                  child: PlanifBrand(
                    badge: appState.unreadCount,
                    onTap: () => showNotificationsSheet(context),
                  ),
                ),
              ),
            ),
            title: Padding(
              // on décale un peu le titre pour qu'il ne touche pas la marque
              padding: const EdgeInsets.only(top: 22),
              child: AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 250),
              style: Theme.of(context).textTheme.titleLarge!.copyWith(
                    fontSize: home ? 32 : 26,
                    fontWeight: FontWeight.w800,
                  ),
              child: FadeThroughSwitcher(
                stateKey: _tab,
                duration: const Duration(milliseconds: 320),
                expand: false,
                child: Text(_titles[_tab]),
              ),
            ),
            ),
          ),
          body: ClipRect(
            child: FadeThroughSwitcher(
              stateKey: _tab,
              slide: Offset(_dir * 0.10, 0),
              child: switch (_tab) {
                0 => Builder(builder: _home),
                1 => const JoinView(),
                _ => const ProfileView(),
              },
            ),
          ),
          bottomNavigationBar: _NavBar(index: _tab, onChanged: _go),
        );
      },
    );
  }

  // ---------- Archivage par glissement ----------

  Widget _archiveBg(Alignment a) => Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        padding: const EdgeInsets.symmetric(horizontal: 24),
        alignment: a,
        decoration: BoxDecoration(
          color: AppColors.accent.withValues(alpha: 0.28),
          borderRadius: BorderRadius.circular(22),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.inventory_2_outlined, color: Colors.white),
            SizedBox(width: 8),
            Text('Archiver', style: TextStyle(fontWeight: FontWeight.w700)),
          ],
        ),
      );

  /// Une soirée terminée peut être archivée en la glissant des deux côtés.
  Widget _swipeCard(BuildContext ctx, Party p) {
    final card = PartyCard(party: p, meId: appState.me.id);
    if (!p.isPast) return card;
    return Dismissible(
      key: ValueKey('archive_${p.id}'),
      background: _archiveBg(Alignment.centerLeft),
      secondaryBackground: _archiveBg(Alignment.centerRight),
      confirmDismiss: (_) async {
        // v3.2 : l'archivage est personnel, chaque participant peut archiver de son côté
        return confirmArchive(ctx, p);
      },
      onDismissed: (_) {
        appState.archive(p);
        ScaffoldMessenger.of(ctx)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(
            content: Text('« ${p.name} » archivée de ton côté (Profil › Archive)'),
            action: SnackBarAction(label: 'Annuler', onPressed: () => appState.unarchive(p)),
          ));
      },
      child: card,
    );
  }

  // ---------- Accueil ----------

  Widget _home(BuildContext ctx) {
    final list = appState.homeParties;
    // ctx est sous le Scaffold : son padding inclut la barre du bas (extendBody)
    final bottom = MediaQuery.of(ctx).padding.bottom;
    return Column(
      children: [
        Expanded(
          // les cartes s'estompent en bas : transition douce vers l'album
          child: ShaderMask(
            blendMode: BlendMode.dstIn,
            shaderCallback: (r) => const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Colors.white, Colors.white, Colors.transparent],
              stops: [0, 0.86, 1],
            ).createShader(r),
            child: ListView(
            padding: const EdgeInsets.only(top: 14, bottom: 36),
            children: [
              if (list.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                      'Aucune soirée pour l\'instant.\nCrée-en une avec le « + » ou rejoins-en une avec la loupe !',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.muted)),
                ),
              if (list.any((p) => p.isPast))
                const Padding(
                  padding: EdgeInsets.fromLTRB(22, 0, 22, 4),
                  child: Text(
                      'Soirée terminée : glisse la carte à gauche ou à droite pour l\'archiver (archivage automatique après 7 jours). Ça ne concerne que toi.',
                      style: TextStyle(color: AppColors.muted, fontSize: 12)),
                ),
              for (var i = 0; i < list.length; i++)
                Reveal(index: i, child: _swipeCard(ctx, list[i])),
              const SizedBox(height: 18),
              // « + » sous la dernière soirée : créer une soirée
              Reveal(
                index: list.length,
                child: Center(
                  child: Pressable(
                    onTap: _create,
                    child: Column(children: [
                      const PlusButton(size: 58),
                      const SizedBox(height: 10),
                      Text('Crée ton événement',
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(color: AppColors.muted)),
                    ]),
                  ),
                ),
              ),
            ],
          ),
          ),
        ),
        // Album au centre, au-dessus de la barre
        Padding(
          padding: EdgeInsets.only(bottom: bottom + 8, top: 4),
          child: const Reveal(
            index: 2,
            child: SizedBox(
              height: 125,
              width: 160,
              child: AlbumSection(),
            ),
          ),
        ),
      ],
    );
  }
}

/// Barre du bas pleine largeur : trois zones égales (Accueil · Loupe · Profil),
/// icônes seules, un trait rouge glisse sous l'onglet actif.
class _NavBar extends StatelessWidget {
  const _NavBar({required this.index, required this.onChanged});
  final int index;
  final ValueChanged<int> onChanged;

  static const _items = [
    (Icons.home_outlined, Icons.home_rounded, 'Accueil'),
    (Icons.search_rounded, Icons.search_rounded, 'Rechercher'),
    (Icons.person_outline, Icons.person, 'Profil'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.72),
        border: const Border(top: BorderSide(color: AppColors.glassBorder)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 60,
          child: Stack(
            children: [
              Row(
                children: [
                  for (var i = 0; i < _items.length; i++)
                    Expanded(
                      child: Semantics(
                        button: true,
                        selected: i == index,
                        label: _items[i].$3,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => onChanged(i),
                          child: Center(
                            child: AnimatedScale(
                              scale: i == index ? 1.12 : 1,
                              duration: const Duration(milliseconds: 220),
                              curve: Curves.easeOutBack,
                              child: AnimatedSwitcher(
                                duration: const Duration(milliseconds: 200),
                                transitionBuilder: (c, a) =>
                                    ScaleTransition(scale: a, child: FadeTransition(opacity: a, child: c)),
                                child: Icon(
                                  i == index ? _items[i].$2 : _items[i].$1,
                                  key: ValueKey(i == index),
                                  size: 28,
                                  color: i == index ? Colors.white : AppColors.muted,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              AnimatedAlign(
                alignment: Alignment(index - 1.0, -1),
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOutCubic,
                child: FractionallySizedBox(
                  widthFactor: 1 / 3,
                  child: Container(
                    width: 36,
                    height: 3,
                    decoration: const BoxDecoration(
                      color: AppColors.accent,
                      borderRadius: BorderRadius.vertical(bottom: Radius.circular(3)),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
