import 'dart:ui';
import 'package:flutter/material.dart';
import '../config.dart';
import '../widgets.dart';
import '../app_state.dart';
import '../brand.dart';
import '../models.dart';
import '../theme/app_theme.dart';
import '../theme/party_themes.dart';
import 'chat_tab.dart';
import 'info_tab.dart';
import 'playlist_tab.dart';
import 'shopping_tab.dart';
import 'welcome_flow.dart';

class PartyScreen extends StatefulWidget {
  const PartyScreen(
      {super.key, required this.party, this.welcome = false, this.initialTab = 0});
  final Party party;

  /// Onglet affiché à l'ouverture (1 = Chat : utilisé par la notification d'un message).
  final int initialTab;

  /// true quand on vient de rejoindre la soirée : joue l'animation d'accueil
  /// (fond flou, « Tu as rejoint… », cartes à faire glisser).
  final bool welcome;

  @override
  State<PartyScreen> createState() => _PartyScreenState();
}

class _PartyScreenState extends State<PartyScreen> with SingleTickerProviderStateMixin {
  late bool _welcome = widget.welcome;
  late final TabController _tc =
      TabController(length: 4, vsync: this, initialIndex: widget.initialTab.clamp(0, 3));
  bool _joining = false;

  @override
  void initState() {
    super.initState();
    _tc.addListener(_chatWatch);
    appState.addListener(_chatWatch);
    appState.openPartyId = widget.party.id;
    WidgetsBinding.instance.addPostFrameCallback((_) => _chatWatch());
  }

  /// Quand l'onglet Chat est à l'écran, les messages sont lus (le « 9+ » disparaît) et
  /// aucune notification n'est envoyée pour cette soirée.
  void _chatWatch() {
    if (!mounted) return;
    if (_tc.index == 1) {
      appState.openChatPartyId = widget.party.id;
      appState.markChatRead(widget.party);
    } else if (appState.openChatPartyId == widget.party.id) {
      appState.openChatPartyId = null;
    }
  }

  @override
  void dispose() {
    appState.removeListener(_chatWatch);
    if (appState.openChatPartyId == widget.party.id) appState.openChatPartyId = null;
    if (appState.openPartyId == widget.party.id) appState.openPartyId = null;
    _tc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final party = widget.party;
    final pal = paletteOf(party.themeId); // null = style de base de l'appli
    final tabs = ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final unread = appState.unreadChat(party);
        return Scaffold(
          appBar: AppBar(
            title: Text(party.name),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(52),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: TabBar(
                  controller: _tc,
                  dividerColor: Colors.transparent,
                  tabs: [
                    const Tab(height: 40, text: 'Infos'),
                    Tab(
                      height: 40,
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        const Text('Chat'),
                        if (unread > 0) ...[const SizedBox(width: 6), CountBadge(unread)],
                      ]),
                    ),
                    const Tab(height: 40, text: 'Playlist'),
                    const Tab(height: 40, text: 'Courses'),
                  ],
                ),
              ),
            ),
          ),
          body: TabBarView(
            controller: _tc,
            children: [
              InfoTab(party: party),
              ChatTab(party: party),
              PlaylistTab(party: party),
              ShoppingTab(party: party),
            ],
          ),
        );
      },
    );
    final page = pal == null ? tabs : PartyThemed(palette: pal, child: tabs);
    final me = appState.me.id;
    // Soirée publique pas encore rejointe : page floutée avec un bouton « Rejoindre »
    if (!_welcome && !party.isMember(me)) {
      return Stack(children: [page, Positioned.fill(child: _joinGate(context, party, pal))]);
    }
    if (!_welcome) return page;
    // les cartes d'accueil prennent le thème de la soirée (couleurs, arrondis, boutons)
    final Widget welcome = Material(
      type: MaterialType.transparency,
      child: WelcomeOverlay(
        party: party,
        palette: pal,
        onDone: () {
          if (mounted) setState(() => _welcome = false);
        },
      ),
    );
    return Stack(
      children: [
        page,
        Positioned.fill(
          child: pal == null
              ? welcome
              : Theme(
                  data: themeForPalette(pal),
                  child: PartyLook(palette: pal, child: welcome),
                ),
        ),
      ],
    );
  }

  Widget _joinGate(BuildContext context, Party party, PartyPalette? pal) {
    final tt = Theme.of(context).textTheme;
    return Material(
      type: MaterialType.transparency,
      child: Stack(children: [
        Positioned.fill(
          child: ClipRect(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
              child: ColoredBox(color: Colors.black.withValues(alpha: 0.55)),
            ),
          ),
        ),
        SafeArea(
          child: Align(
            alignment: Alignment.topLeft,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: IconButton(
                tooltip: 'Retour',
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: () => Navigator.maybePop(context),
              ),
            ),
          ),
        ),
        Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(party.name,
                    textAlign: TextAlign.center,
                    style: tt.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                Text('Rejoins la soirée pour voir les détails',
                    textAlign: TextAlign.center,
                    style: tt.bodyMedium?.copyWith(color: Colors.white70)),
                const SizedBox(height: 22),
                FilledButton.icon(
                  onPressed: _joining ? null : () => _join(party),
                  icon: _joining
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.login_rounded),
                  label: const Text('Rejoindre'),
                  style: FilledButton.styleFrom(minimumSize: const Size(200, 52)),
                ),
              ],
            ),
          ),
        ),
      ]),
    );
  }

  Future<void> _join(Party party) async {
    setState(() => _joining = true);
    try {
      if (!await requireSignIn(context) || !mounted) return;
      final err = kUseFirebase
          ? await appState.joinPublicRemote(party)
          : appState.joinPublic(party);
      if (!mounted) return;
      if (err != null) {
        snack(context, err);
        return;
      }
      // on a rejoint : même animation d'accueil que pour un code ou un lien
      setState(() => _welcome = true);
    } finally {
      if (mounted) setState(() => _joining = false);
    }
  }
}
