import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models.dart';
import '../playlist_export.dart';
import '../theme/app_theme.dart';
import '../widgets.dart';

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
  String? _link; // dernier lien Soundiiz (pour le copier à la main)

  Future<void> _soundiiz() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final link = await createSoundiizLink(widget.party.name, widget.tracks);
      _link = link;
      // Sur téléphone, un lien ouvert « hors de l'appli » peut être capté par l'appli Deezer / Spotify
      // (page blanche « La page ne s'est pas chargée »). On l'ouvre donc d'abord dans une fenêtre
      // de navigateur intégrée (Chrome Custom Tab), qui garde toute la connexion dans le navigateur.
      final uri = Uri.parse(link);
      var ok = false;
      try {
        ok = await launchUrl(uri, mode: LaunchMode.inAppBrowserView);
      } catch (_) {
        ok = false;
      }
      if (!ok) ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!mounted) return;
      if (ok) {
        setState(() => _busy = false);
      } else {
        // Navigateur introuvable : on copie le lien pour le coller soi-même.
        await Clipboard.setData(ClipboardData(text: link));
        if (!mounted) return;
        setState(() {
          _busy = false;
          _error = 'Impossible d\'ouvrir le navigateur. Le lien a été copié : colle-le dans ton navigateur.';
        });
      }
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
              onPressed: _busy ? null : _soundiiz,
              icon: _busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.library_music_rounded),
              label: Text(_busy ? 'Préparation du lien…' : 'Envoyer vers Deezer, Spotify…'),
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
                  'Si une appli (Deezer…) s\'ouvre à la place du navigateur ou affiche une page vide, '
                  'copie le lien et colle-le dans Chrome.',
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
