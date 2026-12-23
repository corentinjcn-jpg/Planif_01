import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:gal/gal.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import '../app_state.dart';
import '../cloud/cloud.dart';
import '../config.dart';
import '../models.dart';
import '../theme/app_theme.dart';
import '../theme/party_themes.dart';
import '../theme/theme_art.dart';
import '../utils.dart';
import '../widgets.dart';

/// Album en mode Firebase : de VRAIES photos, une section par soirée.
///
/// Économie d'espace : chaque photo est réduite à 1080 px et compressée en JPEG
/// (≈ 80-150 Ko) + une miniature de 240 px (≈ 6 Ko) pour les grilles.
/// Les photos restent après l'archivage de la soirée.
class CloudAlbumsScreen extends StatelessWidget {
  const CloudAlbumsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final albums = appState.albums;
        return Scaffold(
          appBar: AppBar(title: const Text('Album')),
          body: albums.isEmpty
              ? const Center(
                  child: Text('Rejoins une soirée pour y ajouter des photos.',
                      style: TextStyle(color: AppColors.muted)))
              : ListView(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 32),
                  children: [
                    for (final party in albums) _AlbumCard(party: party),
                    if (albums.any((p) => p.photoCount > 0)) ...[
                      const SizedBox(height: 16),
                      Center(
                        child: IconButton.filled(
                          tooltip: 'Photos au hasard',
                          iconSize: 30,
                          icon: const Icon(Icons.shuffle_rounded),
                          onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute<void>(
                                  builder: (_) => RandomPhotosScreen(parties: albums))),
                        ),
                      ),
                    ],
                  ],
                ),
        );
      },
    );
  }
}

/// Une soirée dans la liste des albums, habillée avec le thème choisi pour elle.
class _AlbumCard extends StatelessWidget {
  const _AlbumCard({required this.party});
  final Party party;

  @override
  Widget build(BuildContext context) {
    final pal = paletteOf(party.themeId);
    final radius = BorderRadius.circular(pal?.cardRadius ?? 18);
    final thumb = party.coverThumb;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(children: [
          if (pal != null) Positioned.fill(child: ThemeArt(pal, strength: 0.7)),
          Material(
            color: pal?.cardFill.withValues(alpha: 0.45) ?? AppColors.glassFillStrong,
            shape: RoundedRectangleBorder(
                borderRadius: radius,
                side: BorderSide(color: pal?.border ?? AppColors.glassBorder)),
            child: ListTile(
              contentPadding: const EdgeInsets.fromLTRB(16, 8, 12, 8),
              leading: thumb == null
                  ? null
                  : ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.memory(thumb,
                          width: 52, height: 52, fit: BoxFit.cover, gaplessPlayback: true)),
              title: Text(party.name),
              subtitle: Text('${party.photoCount} photo(s) · ${fmtDate(party.date)}'),
              trailing:
                  Icon(Icons.chevron_right_rounded, color: pal?.accentText ?? AppColors.muted),
              onTap: () => openPartyAlbum(context, party),
            ),
          ),
        ]),
      ),
    );
  }
}

/// La page d'une soirée avec toutes ses photos, dans son thème.
void openPartyAlbum(BuildContext context, Party party) {
  final pal = paletteOf(party.themeId);
  final page = Scaffold(
      appBar: AppBar(title: Text(party.name)),
      body: SafeArea(child: ListView(children: [partyPhotos(party)])));
  Navigator.push(
      context,
      MaterialPageRoute<void>(
          builder: (_) => pal == null ? page : PartyThemed(palette: pal, child: page)));
}

/// Enregistre toutes les photos d'une soirée dans un album du téléphone.
Future<void> downloadAlbum(BuildContext context, Party party) async {
  final c = cloud;
  if (c == null) return;
  try {
    if (!await Gal.hasAccess(toAlbum: true) && !await Gal.requestAccess(toAlbum: true)) {
      if (context.mounted) snack(context, 'Autorise l\'accès aux photos pour télécharger.');
      return;
    }
    final photos = await c.photos(party.id).first;
    photos.sort((a, b) => a.at.compareTo(b.at)); // de la plus ancienne à la plus récente
    final d = party.date;
    final album = 'Planif - ${party.name} ${d.day}-${d.month}-${d.year}'
        .replaceAll(RegExp(r'[\\/:*?"<>|]'), ' ');
    var ok = 0;
    for (var i = 0; i < photos.length; i++) {
      if (context.mounted) snack(context, 'Téléchargement ${i + 1} / ${photos.length}…');
      final bytes = await c.photoFull(party.id, photos[i].id);
      if (bytes == null) continue;
      await Gal.putImageBytes(bytes,
          album: album, name: 'planif_${(i + 1).toString().padLeft(3, '0')}');
      ok++;
    }
    if (context.mounted) snack(context, '$ok photo(s) dans l\'album « $album »');
  } catch (e) {
    debugPrint('téléchargement : $e');
    if (context.mounted) snack(context, 'Téléchargement interrompu, réessaie.');
  }
}

/// Mode aléatoire : des photos de toutes les soirées, à faire glisser.
class RandomPhotosScreen extends StatefulWidget {
  const RandomPhotosScreen({super.key, required this.parties});
  final List<Party> parties;
  @override
  State<RandomPhotosScreen> createState() => _RandomPhotosScreenState();
}

class _RandomPhotosScreenState extends State<RandomPhotosScreen> {
  /// Une case par photo, mélangées : (soirée, rang de la photo).
  late final List<(Party, int)> _slots = [
    for (final p in widget.parties)
      for (var i = 0; i < p.photoCount; i++) (p, i),
  ]..shuffle();

  // Les listes et les images sont gardées pour ne pas les relire à chaque glissement.
  final Map<String, Future<List<PhotoMeta>>> _lists = {};
  final Map<String, Future<(PhotoMeta, Uint8List)?>> _loaded = {};

  Future<(PhotoMeta, Uint8List)?> _load(Party p, int i) =>
      _loaded.putIfAbsent('${p.id}/$i', () async {
        final list = await _lists.putIfAbsent(p.id, () => cloud!.photos(p.id).first);
        if (list.isEmpty) return null;
        final meta = list[i % list.length];
        return (meta, await cloud!.photoFull(p.id, meta.id) ?? meta.thumb);
      });

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Au hasard')),
      body: PageView.builder(
        itemCount: _slots.length,
        itemBuilder: (context, index) {
          final (party, i) = _slots[index];
          return FutureBuilder<(PhotoMeta, Uint8List)?>(
            future: _load(party, i),
            builder: (context, snap) {
              if (snap.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              final data = snap.data;
              if (data == null) return const Center(child: Text('Photo indisponible.'));
              final (meta, bytes) = data;
              final n = party.members.length;
              return SafeArea(
                child: Column(children: [
                  Expanded(
                      child: Center(
                          child: Image.memory(bytes, fit: BoxFit.contain, gaplessPlayback: true))),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                    child: Column(children: [
                      Text(party.name, textAlign: TextAlign.center, style: tt.titleMedium),
                      const SizedBox(height: 4),
                      Text(
                          '${fmtDate(party.date)} · $n participant${n > 1 ? 's' : ''}'
                          '\nEnvoyée par ${party.nameOf(meta.by)}',
                          textAlign: TextAlign.center,
                          style: tt.bodySmall?.copyWith(color: AppColors.muted)),
                      const SizedBox(height: 8),
                      FilledButton.tonal(
                        onPressed: () => openPartyAlbum(context, party),
                        child: const Text('Voir toutes les photos de la soirée'),
                      ),
                    ]),
                  ),
                ]),
              );
            },
          );
        },
      ),
    );
  }
}

class _PartyAlbum extends StatefulWidget {
  const _PartyAlbum({required this.party, required this.initiallyOpen});
  final Party party;
  final bool initiallyOpen;

  @override
  State<_PartyAlbum> createState() => _PartyAlbumState();
}

class _PartyAlbumState extends State<_PartyAlbum> {
  /// Flux des photos : créé seulement quand la section est ouverte, et conservé
  /// pendant les reconstructions (sinon chaque rebuild relirait toutes les miniatures).
  Stream<List<PhotoMeta>>? _photos;

  Party get party => widget.party;

  @override
  void initState() {
    super.initState();
    if (widget.initiallyOpen) _photos = cloud!.photos(party.id);
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        // fermé = aucune photo chargée = aucune lecture facturée
        initiallyExpanded: widget.initiallyOpen,
        onExpansionChanged: (open) {
          if (open) setState(() => _photos = cloud!.photos(party.id));
        },
        tilePadding: const EdgeInsets.symmetric(horizontal: 8),
        title: Text(party.name, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text('${party.photoCount} photo${party.photoCount > 1 ? 's' : ''} · ${fmtDate(party.date)}',
            style: tt.bodySmall?.copyWith(color: AppColors.muted)),
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 6),
              child: Wrap(spacing: 8, runSpacing: 6, children: [
                FilledButton.tonalIcon(
                  onPressed: () => addPhotos(context, party),
                  icon: const Icon(Icons.add_a_photo_outlined, size: 18),
                  label: const Text('Ajouter des photos'),
                ),
                if (!kIsWeb && party.photoCount > 0)
                  OutlinedButton.icon(
                    onPressed: () => downloadAlbum(context, party),
                    icon: const Icon(Icons.download_rounded, size: 18),
                    label: const Text('Télécharger l\'album'),
                  ),
              ]),
            ),
          ),
          if (_photos != null)
          StreamBuilder<List<PhotoMeta>>(
            stream: _photos,
            builder: (context, snap) {
              if (snap.hasError) {
                return const Padding(
                    padding: EdgeInsets.all(16), child: Text('Photos indisponibles.'));
              }
              if (!snap.hasData) {
                return const Padding(
                    padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()));
              }
              final photos = snap.data!;
              if (photos.isEmpty) {
                return const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('Pas encore de photo.',
                        style: TextStyle(color: AppColors.muted)));
              }
              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3, mainAxisSpacing: 6, crossAxisSpacing: 6),
                itemCount: photos.length,
                itemBuilder: (context, i) => GestureDetector(
                  onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => CloudPhotoViewer(party: party, photos: photos, start: i))),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.memory(photos[i].thumb, fit: BoxFit.cover, gaplessPlayback: true),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------
//  Ajout de photos (choix → réduction → compression → envoi)
// ---------------------------------------------------------------------

Future<void> addPhotos(BuildContext context, Party party) async {
  if (DateTime.now().isAfter(party.date.add(const Duration(days: 7)))) {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Ajout de photos fermé : plus de 7 jours après la soirée.')));
    return;
  }
  final c = cloud;
  if (c == null) return;
  final room = kMaxPhotosPerParty - party.photoCount;
  if (room <= 0) {
    snack(context, 'Limite de $kMaxPhotosPerParty photos atteinte pour cette soirée.');
    return;
  }
  final source = await showModalBottomSheet<ImageSource>(
    context: context,
    builder: (ctx) => SafeArea(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        ListTile(
          leading: const Icon(Icons.photo_library_outlined),
          title: const Text('Choisir des photos'),
          onTap: () => Navigator.pop(ctx, ImageSource.gallery),
        ),
        ListTile(
          leading: const Icon(Icons.photo_camera_outlined),
          title: const Text('Prendre une photo'),
          onTap: () => Navigator.pop(ctx, ImageSource.camera),
        ),
        const SizedBox(height: 8),
      ]),
    ),
  );
  if (source == null || !context.mounted) return;
  final picker = ImagePicker();
  // Le sélecteur réduit déjà les images (taille + qualité) avant de nous les rendre.
  final List<XFile> picked;
  if (source == ImageSource.camera) {
    final one = await picker.pickImage(
      source: ImageSource.camera,
      maxWidth: kPhotoMaxSide,
      maxHeight: kPhotoMaxSide,
      imageQuality: kPhotoQuality,
    );
    picked = one == null ? <XFile>[] : [one];
  } else {
    picked = await picker.pickMultiImage(
      maxWidth: kPhotoMaxSide,
      maxHeight: kPhotoMaxSide,
      imageQuality: kPhotoQuality,
    );
  }
  if (picked.isEmpty || !context.mounted) return;
  final files = picked.take(room).toList();
  if (picked.length > room) {
    snack(context, 'Seulement $room photo(s) de plus possible(s) pour cette soirée.');
  }
  var ok = 0;
  for (var i = 0; i < files.length; i++) {
    if (!context.mounted) return;
    snack(context, 'Envoi de la photo ${i + 1} / ${files.length}…');
    try {
      final bytes = await files[i].readAsBytes();
      final r = await compute(_prepare, bytes);
      await c.addPhoto(party, r[0], r[1]);
      ok++;
    } catch (e) {
      debugPrint('photo : $e');
    }
  }
  if (context.mounted) {
    snack(context, ok == files.length ? '$ok photo(s) ajoutée(s) ✓' : '$ok / ${files.length} photo(s) ajoutée(s)');
  }
}

/// Tourne dans un autre processus (pour ne pas figer l'écran).
/// Retourne [image complète, miniature].
List<Uint8List> _prepare(Uint8List bytes) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) throw Exception('image illisible');
  final im = img.bakeOrientation(decoded);
  final side = kPhotoMaxSide.toInt();
  final landscape = im.width >= im.height;

  var full = bytes;
  final longest = landscape ? im.width : im.height;
  if (longest > side || bytes.length > 400 * 1024) {
    var big = im;
    if (longest > side) {
      big = landscape ? img.copyResize(im, width: side) : img.copyResize(im, height: side);
    }
    full = Uint8List.fromList(img.encodeJpg(big, quality: kPhotoQuality));
  }
  if (full.length > 900 * 1024) throw Exception('photo trop lourde');

  final small = landscape
      ? img.copyResize(im, width: kThumbSide)
      : img.copyResize(im, height: kThumbSide);
  final thumb = Uint8List.fromList(img.encodeJpg(small, quality: 60));
  return [full, thumb];
}

// ---------------------------------------------------------------------
//  Visionneuse plein écran
// ---------------------------------------------------------------------

class CloudPhotoViewer extends StatefulWidget {
  const CloudPhotoViewer({super.key, required this.party, required this.photos, required this.start});
  final Party party;
  final List<PhotoMeta> photos;
  final int start;
  @override
  State<CloudPhotoViewer> createState() => _CloudPhotoViewerState();
}

class _CloudPhotoViewerState extends State<CloudPhotoViewer> {
  late final PageController _pc = PageController(initialPage: widget.start);
  late int _i = widget.start;

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final photos = widget.photos;
    final current = photos[_i];
    final me = appState.me.id;
    final canDelete = current.by == me || widget.party.isAdmin(me);
    return Scaffold(
      appBar: AppBar(
        title: Text('${_i + 1} / ${photos.length}'),
        actions: [
          IconButton(
            tooltip: 'Photo phare de la soirée',
            icon: const Icon(Icons.star_border_rounded),
            onPressed: () {
              appState.setCoverThumb(widget.party, current.thumb);
              snack(context, 'Photo phare mise à jour ⭐');
            },
          ),
          if (canDelete)
            IconButton(
              tooltip: 'Supprimer la photo',
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: () async {
                if (!await confirm(context, 'Supprimer cette photo pour tout le monde ?')) return;
                await cloud?.deletePhoto(widget.party.id, current.id);
                if (context.mounted) Navigator.pop(context);
              },
            ),
        ],
      ),
      body: PageView.builder(
        controller: _pc,
        itemCount: photos.length,
        onPageChanged: (i) => setState(() => _i = i),
        itemBuilder: (_, i) => FutureBuilder<Uint8List?>(
          future: cloud?.photoFull(widget.party.id, photos[i].id),
          builder: (context, snap) {
            // la miniature s'affiche tout de suite, l'image complète la remplace
            final bytes = snap.data ?? photos[i].thumb;
            return InteractiveViewer(
              child: Center(
                child: Image.memory(bytes, fit: BoxFit.contain, gaplessPlayback: true),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Les photos d'une soirée, pour la page d'archive.
Widget partyPhotos(Party p) => _PartyAlbum(party: p, initiallyOpen: true);
