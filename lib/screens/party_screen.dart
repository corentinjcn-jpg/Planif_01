import 'package:flutter/material.dart';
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
  const PartyScreen({super.key, required this.party, this.welcome = false});
  final Party party;

  /// true quand on vient de rejoindre la soirée : joue l'animation d'accueil
  /// (fond flou, « Tu as rejoint… », cartes à faire glisser).
  final bool welcome;

  @override
  State<PartyScreen> createState() => _PartyScreenState();
}

class _PartyScreenState extends State<PartyScreen> with SingleTickerProviderStateMixin {
  late bool _welcome = widget.welcome;
  late final TabController _tc = TabController(length: 4, vsync: this);

  @override
  void initState() {
    super.initState();
    _tc.addListener(_chatWatch);
    appState.addListener(_chatWatch);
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
    if (!_welcome) return page;
    return Stack(
      children: [
        page,
        Positioned.fill(
          // Material transparent : donne aux textes leur style normal
          // (sans lui : texte rouge géant souligné de jaune + débordement).
          child: Material(
            type: MaterialType.transparency,
            child: WelcomeOverlay(
              party: party,
              onDone: () {
                if (mounted) setState(() => _welcome = false);
              },
            ),
          ),
        ),
      ],
    );
  }
}
