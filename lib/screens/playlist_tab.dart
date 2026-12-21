import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../app_state.dart';
import '../config.dart';
import '../mock_music.dart';
import '../models.dart';
import '../music_search.dart';
import '../theme/app_theme.dart';
import '../widgets.dart';
import 'export_sheet.dart';

/// Onglet « Playlist » : les titres ajoutés en haut, les propositions en attente
/// dessous, et un gros bouton « Proposer un titre » toujours à portée de main.
class PlaylistTab extends StatelessWidget {
  const PlaylistTab({super.key, required this.party});
  final Party party;

  @override
  Widget build(BuildContext context) {
    final me = appState.me.id;
    final isAdmin = party.isAdmin(me);
    final tt = Theme.of(context).textTheme;

    if (!party.playlistVisible && !isAdmin) {
      return const Center(
          child: Padding(
        padding: EdgeInsets.all(24),
        child: Text('🔒 La playlist est gardée secrète par l\'organisateur.',
            textAlign: TextAlign.center),
      ));
    }

    final accepted = party.proposals.where((p) => p.accepted).toList();
    final pending = party.proposals.where((p) => !p.accepted).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
      children: [
        // ---------- En-tête : actions ----------
        Row(children: [
          Expanded(
            child: FilledButton.icon(
              onPressed: () => _openSearch(context),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Proposer un titre'),
            ),
          ),
          const SizedBox(width: 10),
          // Export vers Deezer / Spotify via Soundiiz (v3.1.01).
          OutlinedButton.icon(
            onPressed: accepted.isEmpty ? null : () => _export(context, accepted),
            icon: const Icon(Icons.ios_share_rounded, size: 18),
            label: const Text('Exporter'),
          ),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          Icon(Icons.info_outline_rounded, size: 15, color: AppColors.muted),
          const SizedBox(width: 6),
          Expanded(
            child: Text(_modeText(), style: tt.bodySmall?.copyWith(color: AppColors.muted)),
          ),
        ]),
        const SizedBox(height: 18),

        // ---------- Les musiques ajoutées ----------
        _SectionTitle(
            icon: Icons.queue_music_rounded, title: 'Dans la playlist', count: accepted.length),
        const SizedBox(height: 8),
        if (accepted.isEmpty)
          _EmptyPlaylist(onAdd: () => _openSearch(context))
        else
          Glass(
            padding: const EdgeInsets.symmetric(vertical: 4),
            radius: 20,
            child: Column(children: [
              for (var i = 0; i < accepted.length; i++) ...[
                if (i > 0)
                  const Divider(height: 1, indent: 72, color: AppColors.glassBorder),
                _TrackRow(party: party, proposal: accepted[i], index: i + 1, isAdmin: isAdmin),
              ],
            ]),
          ),

        // ---------- En attente ----------
        if (pending.isNotEmpty) ...[
          const SizedBox(height: 22),
          _SectionTitle(
              icon: Icons.hourglass_top_rounded,
              title: 'Propositions en attente',
              count: pending.length),
          const SizedBox(height: 8),
          Glass(
            padding: const EdgeInsets.symmetric(vertical: 4),
            radius: 20,
            child: Column(children: [
              for (var i = 0; i < pending.length; i++) ...[
                if (i > 0)
                  const Divider(height: 1, indent: 72, color: AppColors.glassBorder),
                _TrackRow(party: party, proposal: pending[i], isAdmin: isAdmin),
              ],
            ]),
          ),
        ],

        // ---------- Démo (uniquement en mode local) ----------
        if (kDemoData && party.playlistMode != PlaylistMode.direct) ...[
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () {
                final ok = appState.simulateFriendVote(party);
                snack(context, ok ? 'Un ami a voté (démo)' : 'Rien à voter pour le moment');
              },
              icon: const Icon(Icons.science_outlined, size: 18),
              label: const Text('Démo : vote d\'un ami'),
            ),
          ),
        ],
      ],
    );
  }

  String _modeText() => switch (party.playlistMode) {
        PlaylistMode.direct => 'Mode direct : tout titre proposé est ajouté tout de suite.',
        PlaylistMode.threshold =>
          'Mode votes : un titre est ajouté à partir de ${party.thresholdVotes} vote(s).',
        PlaylistMode.organizer => 'Mode organisateur : les admins valident les titres.',
      };

  void _openSearch(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.sheet,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (_) => _SearchSheet(party: party),
    );
  }

  void _export(BuildContext context, List<Proposal> accepted) =>
      showExportSheet(context, party, [for (final p in accepted) p.track]);
}

// =====================================================================
//  Petits composants
// =====================================================================

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.icon, required this.title, required this.count});
  final IconData icon;
  final String title;
  final int count;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Row(children: [
      Icon(icon, size: 20, color: Theme.of(context).colorScheme.tertiary),
      const SizedBox(width: 8),
      Text(title, style: tt.titleMedium),
      const SizedBox(width: 8),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: AppColors.glassFillStrong,
          borderRadius: BorderRadius.circular(99),
        ),
        child: Text('$count', style: tt.labelMedium?.copyWith(fontWeight: FontWeight.w700)),
      ),
    ]);
  }
}

/// État vide : « Pas encore de musique ajoutée » + le gros « + Proposer un titre ».
class _EmptyPlaylist extends StatelessWidget {
  const _EmptyPlaylist({required this.onAdd});
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Glass(
      radius: 20,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      child: SizedBox(
        width: double.infinity,
        child: Column(children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.18),
              border: Border.all(color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.5)),
            ),
            child: Icon(Icons.music_note_rounded, size: 30, color: Theme.of(context).colorScheme.tertiary),
          ),
          const SizedBox(height: 14),
          Text('Pas encore de musique ajoutée', style: tt.titleMedium),
          const SizedBox(height: 4),
          Text('Lance l\'ambiance : propose le premier titre !',
              textAlign: TextAlign.center,
              style: tt.bodySmall?.copyWith(color: AppColors.muted)),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Proposer un titre'),
          ),
        ]),
      ),
    );
  }
}

/// Pochette du titre (ou une icône si on n'en a pas).
class _Cover extends StatelessWidget {
  const _Cover(this.track, {this.size = 48});
  final Track track;
  final double size;

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Theme.of(context).colorScheme.primary, Theme.of(context).colorScheme.secondary],
        ),
      ),
      child: Icon(Icons.music_note_rounded, color: Colors.white70, size: size * 0.5),
    );
    final url = track.artwork;
    if (url == null) return fallback;
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Image.network(
        url,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => fallback,
        loadingBuilder: (_, child, progress) => progress == null ? child : fallback,
      ),
    );
  }
}

class _TrackRow extends StatelessWidget {
  const _TrackRow({
    required this.party,
    required this.proposal,
    required this.isAdmin,
    this.index,
  });
  final Party party;
  final Proposal proposal;
  final bool isAdmin;
  final int? index;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final me = appState.me.id;
    final p = proposal;
    final voted = p.votes.contains(me);
    final showVotes = party.playlistMode != PlaylistMode.direct;
    final threshold = !p.accepted && party.playlistMode == PlaylistMode.threshold;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 6, 8),
      child: Row(children: [
        SizedBox(
          width: 20,
          child: index == null
              ? null
              : Text('$index',
                  textAlign: TextAlign.center,
                  style: tt.labelMedium?.copyWith(color: AppColors.muted)),
        ),
        const SizedBox(width: 8),
        _Cover(p.track),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(p.track.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
              Text(p.track.artist,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: tt.bodySmall?.copyWith(color: AppColors.text.withValues(alpha: 0.8))),
              Text(
                'proposé par ${party.nameOf(p.proposedBy)}'
                '${threshold ? ' · ${p.votes.length}/${party.thresholdVotes} votes' : ''}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: tt.labelSmall?.copyWith(color: AppColors.muted),
              ),
            ],
          ),
        ),
        if (showVotes)
          TextButton.icon(
            style: TextButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 8),
            ),
            onPressed: () => appState.toggleVote(party, p, me),
            icon: Icon(voted ? Icons.thumb_up_rounded : Icons.thumb_up_outlined, size: 18),
            label: Text('${p.votes.length}'),
          ),
        if (isAdmin && !p.accepted && party.playlistMode == PlaylistMode.organizer)
          IconButton(
            tooltip: 'Accepter',
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.check_rounded),
            onPressed: () => appState.setAccepted(p, true),
          ),
        if (isAdmin)
          IconButton(
            tooltip: 'Retirer',
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.close_rounded, size: 20),
            onPressed: () => appState.removeProposal(party, p),
          ),
      ]),
    );
  }
}

// =====================================================================
//  Recherche de titres (feuille qui monte du bas)
// =====================================================================

class _SearchSheet extends StatefulWidget {
  const _SearchSheet({required this.party});
  final Party party;
  @override
  State<_SearchSheet> createState() => _SearchSheetState();
}

class _SearchSheetState extends State<_SearchSheet> {
  final _c = TextEditingController();
  Timer? _debounce;
  int _req = 0; // pour ignorer les réponses arrivées en retard
  bool _loading = false;
  bool _offline = false;
  String? _genre; // raccourci de genre sélectionné
  List<Track> _results = [];

  @override
  void dispose() {
    _debounce?.cancel();
    _c.dispose();
    super.dispose();
  }

  bool _isAdded(Track t) => widget.party.proposals.any((x) => x.track.sameAs(t));

  void _add(Track t) {
    final ok = appState.proposeTrack(widget.party, t);
    HapticFeedback.selectionClick();
    // la feuille reste ouverte : on peut enchaîner plusieurs titres
    setState(() {});
    if (!ok) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Ce titre est déjà dans la liste.')));
    }
  }

  void _onChanged(String v) {
    _debounce?.cancel();
    _genre = null;
    final q = v.trim();
    if (q.length < 2) {
      _req++;
      setState(() {
        _results = [];
        _loading = false;
        _offline = false;
      });
      return;
    }
    setState(() => _loading = true);
    _debounce = Timer(const Duration(milliseconds: 400), () => _run(q));
  }

  Future<void> _run(String q) async {
    final id = ++_req;
    final r = await searchMusic(q);
    if (!mounted || id != _req) return;
    setState(() {
      _results = r.tracks;
      _offline = r.offline;
      _loading = false;
    });
  }

  /// Un genre = sélection locale instantanée (pas de réseau).
  void _pickGenre(String g) {
    _debounce?.cancel();
    _req++;
    FocusScope.of(context).unfocus();
    _c.clear();
    final local = searchLocal(g, limit: 40);
    setState(() {
      _genre = g;
      _results = local;
      _loading = false;
      _offline = false;
    });
    // Le catalogue local n'a pas de pochettes : on les récupère (1 requête par artiste).
    _addCovers(local, g);
  }

  Future<void> _addCovers(List<Track> local, String g) async {
    final id = _req;
    final withCovers = await withArtwork(local);
    if (!mounted || id != _req || _genre != g) return;
    setState(() => _results = withCovers);
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final q = _c.text.trim();
    final media = MediaQuery.of(context);

    // Avec le clavier, la feuille garde une hauteur raisonnable (au lieu de monter jusqu'en haut
    // de l'écran) : on retire d'abord la place du clavier, puis on prend une partie du reste.
    final keyboard = media.viewInsets.bottom;
    final sheetHeight = keyboard > 0
        ? (media.size.height - keyboard - media.padding.top) * 0.80
        : media.size.height * 0.78;
    return Padding(
      padding: EdgeInsets.only(bottom: keyboard),
      child: SizedBox(
        height: sheetHeight,
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              controller: _c,
              autofocus: true,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search_rounded),
                hintText: 'Un artiste ou un titre (ex : Jul, One more time…)',
                suffixIcon: q.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          _c.clear();
                          _onChanged('');
                        },
                      ),
              ),
              onChanged: _onChanged,
              onSubmitted: (v) {
                _debounce?.cancel();
                if (v.trim().length >= 2) {
                  setState(() => _loading = true);
                  _run(v.trim());
                }
              },
            ),
          ),
          if (_loading) const LinearProgressIndicator(minHeight: 2),
          if (_offline)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
              child: Row(children: [
                const Icon(Icons.wifi_off_rounded, size: 16, color: AppColors.muted),
                const SizedBox(width: 8),
                Expanded(
                  child: Text('Recherche en ligne indisponible : catalogue de secours.',
                      style: tt.bodySmall?.copyWith(color: AppColors.muted)),
                ),
              ]),
            ),
          Expanded(child: _body(tt, q)),
        ]),
      ),
    );
  }

  Widget _body(TextTheme tt, String q) {
    final showResults = _results.isNotEmpty;
    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        // ----- Raccourcis de genres (quand on ne cherche rien) -----
        if (q.isEmpty) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
            child: Text(_genre == null ? 'Parcourir par style' : 'Style : $_genre',
                style: tt.titleSmall),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(spacing: 8, runSpacing: 8, children: [
              for (final g in genreShortcuts)
                ChoiceChip(
                  label: Text(g),
                  selected: _genre == g,
                  onSelected: (_) => _pickGenre(g),
                ),
            ]),
          ),
          const SizedBox(height: 8),
          if (_genre == null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Text(
                'Tape un artiste ou un titre : tous les styles sont possibles, '
                'des millions de morceaux sont disponibles.',
                style: tt.bodySmall?.copyWith(color: AppColors.muted),
              ),
            ),
        ],

        // ----- Résultats -----
        if (showResults)
          for (final t in _results) _resultTile(t),

        if (!_loading && q.length >= 2 && !showResults)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
            child: Text('Aucun résultat pour « $q ».',
                style: tt.bodyMedium?.copyWith(color: AppColors.muted)),
          ),

        // ----- Titre libre -----
        if (q.isNotEmpty)
          ListTile(
            leading: const Icon(Icons.edit_note_rounded),
            title: Text('Ajouter « $q » tel quel'),
            subtitle: const Text('Si tu ne trouves pas le titre'),
            onTap: () => _add(Track(q, 'Titre libre')),
          ),
      ],
    );
  }

  Widget _resultTile(Track t) {
    final added = _isAdded(t);
    return ListTile(
      leading: _Cover(t, size: 46),
      title: Text(t.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        t.genre == null || t.artwork == null ? t.artist : '${t.artist} · ${t.genre}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: added
          ? Icon(Icons.check_circle_rounded, color: Theme.of(context).colorScheme.tertiary)
          : const Icon(Icons.add_circle_outline_rounded),
      onTap: added ? null : () => _add(t),
    );
  }
}
