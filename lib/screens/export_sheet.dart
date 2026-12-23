import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models.dart';
import '../playlist_export.dart';
import '../theme/app_theme.dart';
import '../widgets.dart';
import 'web_view_screen.dart';

/// Feuille « Exporter la playlist » : lien Soundiiz (Deezer, Spotify…),
/// copie de la liste, copie en CSV.
void showExportSheet(BuildContext context, Party party, List<Track> tracks) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: AppColors.sheet,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (_) => _ExportSheet(party: party, tracks: tracks),
  );
}

class _ExportSheet extends StatefulWidget {
  const _ExportSheet({required this.party, required this.tracks});
  final Party party;
  final List<Track> tracks;

  @override
  State<_ExportSheet> createState() => _ExportSheetState();
}

class _ExportSheetState extends State<_ExportSheet> {
  bool _busy = false;
  String? _error;
  String? _link; // lien Soundiiz prêt à ouvrir

  /// Étape 1 : demander le lien à Soundiiz.
  Future<void> _prepare() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final link = await createSoundiizLink(widget.party.name, widget.tracks);
      if (!mounted) return;
      setState(() {
        _busy = false;
        _link = link;
      });
    } on ExportException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'Une erreur est survenue. Essaie la copie de la liste ci-dessous.';
      });
    }
  }

  /// Étape 2 : ouvrir le lien. Appelée directement par un toucher, sinon certains
  /// navigateurs bloquent la nouvelle fenêtre.
  Future<void> _open() async {
    final link = _link!;
    setState(() => _error = null);
    final ok = await openWebLink(link);
    if (ok || !mounted) return;
    await Clipboard.setData(ClipboardData(text: link));
    if (!mounted) return;
    setState(() => _error =
        'Impossible d\'ouvrir le navigateur. Le lien a été copié : colle-le dans ton navigateur.');
  }

  void _copy(String text, String done) {
    Clipboard.setData(ClipboardData(text: text));
    snack(context, done);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final n = widget.tracks.length;
    final tooMany = n > soundiizMaxTracks;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Exporter la playlist', style: tt.titleLarge),
            const SizedBox(height: 4),
            Text('$n titre${n > 1 ? 's' : ''}',
                style: tt.bodyMedium?.copyWith(color: AppColors.muted)),
            const SizedBox(height: 16),

            // ---------- Option principale ----------
            FilledButton.icon(
              onPressed: _busy ? null : (_link == null ? _prepare : _open),
              icon: _busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : Icon(_link == null
                      ? Icons.library_music_rounded
                      : Icons.open_in_browser_rounded),
              label: Text(_busy
                  ? 'Préparation du lien…'
                  : (_link == null ? 'Envoyer vers Deezer, Spotify…' : 'Ouvrir Soundiiz')),
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            ),
            const SizedBox(height: 8),
            Text(
              'Ça ouvre Soundiiz : tu choisis ton service, tu connectes ton compte '
              'et ta playlist est créée. Rien n\'est stocké par notre appli.'
              '${tooMany ? '\nSeuls les $soundiizMaxTracks premiers titres seront envoyés.' : ''}',
              style: tt.bodySmall?.copyWith(color: AppColors.muted),
            ),
            if (_link != null) ...[
              const SizedBox(height: 10),
              Text(
                  'Lien prêt (valable 24 h). Si la page ne s\'affiche pas, copie-le et colle-le '
                  'dans Chrome ou Safari.',
                  style: tt.bodySmall?.copyWith(color: AppColors.muted)),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: _link!));
                  snack(context, 'Lien Soundiiz copié');
                },
                icon: const Icon(Icons.link_rounded, size: 18),
                label: const Text('Copier le lien Soundiiz'),
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 10),
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Icon(Icons.error_outline_rounded, size: 16, color: AppColors.accentText),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(_error!,
                      style: tt.bodySmall?.copyWith(color: AppColors.accentText)),
                ),
              ]),
            ],

            // ---------- Secours ----------
            const SizedBox(height: 22),
            Text('Autres options', style: tt.titleSmall),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => _copy(playlistAsText(widget.tracks), 'Liste copiée'),
              icon: const Icon(Icons.copy_rounded, size: 18),
              label: const Text('Copier la liste (Artiste - Titre)'),
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => _copy(playlistAsCsv(widget.tracks),
                  'CSV copié : colle-le dans un fichier .csv'),
              icon: const Icon(Icons.table_chart_outlined, size: 18),
              label: const Text('Copier au format CSV'),
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            ),
          ],
        ),
      ),
    );
  }
}
