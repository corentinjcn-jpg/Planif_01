import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import '../app_state.dart';
import '../cloud/cloud.dart';
import '../config.dart';
import '../models.dart';
import '../theme/app_theme.dart';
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
                    for (var i = 0; i < albums.length; i++)
                      _PartyAlbum(party: albums[i], initiallyOpen: i == 0),
                  ],
                ),
        );
      },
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
              child: FilledButton.tonalIcon(
                onPressed: () => addPhotos(context, party),
                icon: const Icon(Icons.add_a_photo_outlined, size: 18),
                label: const Text('Ajouter des photos'),
              ),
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
