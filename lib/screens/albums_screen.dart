import 'package:flutter/material.dart';
import '../app_state.dart';
import '../models.dart';
import '../theme/app_theme.dart';
import '../utils.dart';
import '../cloud/cloud.dart';
import 'cloud_albums.dart';
import 'home_sections.dart';

/// Page « Album » : toutes les photos, regroupées par soirée.
class AlbumsScreen extends StatelessWidget {
  const AlbumsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    if (cloud != null) return const CloudAlbumsScreen();
    final tt = Theme.of(context).textTheme;
    final albums = appState.albums.where((p) => p.photoCount > 0).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Album')),
      body: albums.isEmpty
          ? const Center(
              child: Text('Pas encore de photos.\nElles apparaissent après tes soirées.',
                  textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted)))
          : CustomScrollView(
              slivers: [
                for (final p in albums) ...[
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Text(p.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: tt.titleMedium?.copyWith(fontSize: 18)),
                          ),
                          Text('${p.photoCount} photos · ${fmtDate(p.date)}',
                              style: tt.bodySmall?.copyWith(color: AppColors.muted)),
                        ],
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    sliver: SliverGrid(
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        mainAxisSpacing: 6,
                        crossAxisSpacing: 6,
                      ),
                      delegate: SliverChildBuilderDelegate(
                        (context, i) => GestureDetector(
                          onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => PhotoViewer(party: p, start: i))),
                          child: PhotoTile(i + p.name.length, radius: 12),
                        ),
                        childCount: p.photoCount,
                      ),
                    ),
                  ),
                ],
                const SliverToBoxAdapter(child: SizedBox(height: 32)),
              ],
            ),
    );
  }
}

/// Visionneuse plein écran : on glisse pour passer d'une photo à l'autre.
class PhotoViewer extends StatefulWidget {
  const PhotoViewer({super.key, required this.party, required this.start});
  final Party party;
  final int start;
  @override
  State<PhotoViewer> createState() => _PhotoViewerState();
}

class _PhotoViewerState extends State<PhotoViewer> {
  late final PageController _pc = PageController(initialPage: widget.start);
  late int _i = widget.start;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('${_i + 1} / ${widget.party.photoCount}'),
        actions: [
          IconButton(
            tooltip: 'Photo phare de la soirée',
            icon: Icon(widget.party.coverPhotoIndex == _i
                ? Icons.star_rounded
                : Icons.star_border_rounded),
            onPressed: () => setState(() => appState.setCover(
                widget.party, widget.party.coverPhotoIndex == _i ? null : _i)),
          ),
        ],
      ),
      body: PageView.builder(
        controller: _pc,
        itemCount: widget.party.photoCount,
        onPageChanged: (i) => setState(() => _i = i),
        itemBuilder: (_, i) => Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          child: PhotoTile(i + widget.party.name.length, radius: 24),
        ),
      ),
    );
  }
}
