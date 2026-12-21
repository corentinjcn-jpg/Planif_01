import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../app_state.dart';
import '../config.dart';
import '../invite.dart';
import '../models.dart';
import '../theme/app_theme.dart';
import '../theme/motion.dart';
import '../widgets.dart';
import 'create_party_screen.dart';
import 'party_screen.dart';
import 'scan_screen.dart';

/// Onglet « Rejoindre » (loupe) : code ou lien d'invitation, puis la liste
/// des soirées publiques que tout le monde peut rejoindre.
class JoinView extends StatefulWidget {
  const JoinView({super.key});
  @override
  State<JoinView> createState() => _JoinViewState();
}

class _JoinViewState extends State<JoinView> {
  final _c = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final t = data?.text?.trim();
    if (t == null || t.isEmpty) return;
    setState(() {
      _c.text = t;
      _error = null;
    });
  }

  /// Le code vient du champ, ou d'un QR code scanné ([raw]).
  Future<void> _join([String? raw]) async {
    final text = raw ?? _c.text;
    if (!await requireSignIn(context) || !mounted) return;
    // un lien collé (https://…/join/CODE) est reconnu comme un code
    final uri = Uri.tryParse(text.trim());
    final code = (uri != null ? inviteCodeFromUri(uri) : null) ??
        text.trim().split('/').last.toUpperCase();
    final err = kUseFirebase ? await appState.joinByCodeRemote(code) : appState.joinByCode(code);
    if (!mounted) return;
    if (err != null) {
      setState(() => _error = err);
      if (raw != null) snack(context, err);
      return;
    }
    final party = appState.parties.firstWhere((p) => p.code == code);
    _c.clear();
    setState(() => _error = null);
    Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => PartyScreen(party: party, welcome: true)));
  }

  @override
  Widget build(BuildContext context) =>
      ListenableBuilder(listenable: appState, builder: (context, _) => _content(context));

  Widget _content(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final list = appState.discoverable;
    const side = EdgeInsets.symmetric(horizontal: 20);
    return ListView(
      padding: const EdgeInsets.fromLTRB(0, 4, 0, 140),
      children: [
        Padding(
          padding: side,
          child: Glass(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            onTap: () async {
              if (!await requireSignIn(context) || !context.mounted) return;
              Navigator.push(
                  context, MaterialPageRoute(builder: (_) => const CreatePartyScreen()));
            },
            child: Row(children: [
              const PlusButton(size: 44),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Créer une soirée',
                        style: tt.titleSmall?.copyWith(color: AppColors.text, fontSize: 16)),
                    Text('Organise la tienne et invite tes amis',
                        style: tt.bodySmall?.copyWith(color: AppColors.muted)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded),
            ]),
          ),
        ),
        const SizedBox(height: 16),
        Padding(padding: side, child: _form(tt)),
        const SizedBox(height: 22),
        Padding(
          padding: side,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Soirées publiques', style: tt.titleMedium?.copyWith(fontSize: 18)),
            const SizedBox(height: 4),
            Text('Ouvertes à tous, aucun code nécessaire.',
                style: tt.bodySmall?.copyWith(color: AppColors.muted)),
          ]),
        ),
        const SizedBox(height: 8),
        if (list.isEmpty)
          Padding(
            padding: const EdgeInsets.all(24),
            child: Text('Rien de public pour le moment.',
                style: tt.bodyMedium?.copyWith(color: AppColors.muted)),
          ),
        for (var i = 0; i < list.length; i++)
          Reveal(index: i + 1, child: _PublicParty(party: list[i])),
      ],
    );
  }

  Widget _form(TextTheme tt) {
    return Column(
      children: [
        TextField(
          controller: _c,
          textCapitalization: TextCapitalization.characters,
          decoration: InputDecoration(
            hintText: 'Colle un code ou un lien d\'invitation',
            errorText: _error,
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: IconButton(
              tooltip: 'Coller',
              icon: const Icon(Icons.content_paste_rounded),
              onPressed: _paste,
            ),
          ),
          onChanged: (_) {
            if (_error != null) setState(() => _error = null);
          },
          onSubmitted: (_) => _join(),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: FilledButton(onPressed: _join, child: const Text('Rejoindre')),
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () async {
              final code = await Navigator.push<String>(
                  context, MaterialPageRoute(builder: (_) => const ScanScreen()));
              if (code != null && mounted) await _join(code);
            },
            icon: const Icon(Icons.qr_code_scanner),
            label: const Text('Scanner un QR code'),
          ),
        ),
        if (kDemoData)
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Text('Code de démo : FETE24',
              style: tt.bodySmall?.copyWith(color: AppColors.muted)),
        ),
      ],
    );
  }
}

class _PublicParty extends StatelessWidget {
  const _PublicParty({required this.party});
  final Party party;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        PartyCard(party: party, meId: appState.me.id),
        Align(
          alignment: Alignment.centerRight,
          child: Padding(
            padding: const EdgeInsets.only(right: 16, top: 2, bottom: 8),
            child: FilledButton(
              onPressed: () async {
                if (!await requireSignIn(context) || !context.mounted) return;
                final err = kUseFirebase
                    ? await appState.joinPublicRemote(party)
                    : appState.joinPublic(party);
                if (!context.mounted) return;
                if (err != null) {
                  snack(context, err);
                  return;
                }
                Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => PartyScreen(party: party, welcome: true)));
              },
              child: const Text('Rejoindre'),
            ),
          ),
        ),
      ],
    );
  }
}
