import 'package:flutter/material.dart';
import '../app_state.dart';
import '../models.dart';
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

class _PartyScreenState extends State<PartyScreen> {
  late bool _welcome = widget.welcome;

  @override
  Widget build(BuildContext context) {
    final party = widget.party;
    final page = DefaultTabController(
      length: 4,
      child: ListenableBuilder(
        listenable: appState,
        builder: (context, _) => Scaffold(
          appBar: AppBar(
            title: Text(party.name),
            bottom: const PreferredSize(
              preferredSize: Size.fromHeight(52),
              child: Padding(
                padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: TabBar(
                  dividerColor: Colors.transparent,
                  tabs: [
                    Tab(height: 40, text: 'Infos'),
                    Tab(height: 40, text: 'Chat'),
                    Tab(height: 40, text: 'Playlist'),
                    Tab(height: 40, text: 'Courses'),
                  ],
                ),
              ),
            ),
          ),
          body: TabBarView(
            children: [
              InfoTab(party: party),
              ChatTab(party: party),
              PlaylistTab(party: party),
              ShoppingTab(party: party),
            ],
          ),
        ),
      ),
    );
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
