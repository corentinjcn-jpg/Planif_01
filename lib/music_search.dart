import 'dart:convert';
import 'package:http/http.dart' as http;
import 'mock_music.dart';
import 'models.dart';

class MusicSearchResult {
  const MusicSearchResult(this.tracks, {this.offline = false});
  final List<Track> tracks;

  /// true quand la recherche en ligne a échoué : on affiche le catalogue local.
  final bool offline;
}

/// Recherche de musique « tous styles ».
///
/// Utilise l'API publique iTunes Search (gratuite, sans clé, des millions de
/// titres, pochettes incluses). Si elle ne répond pas (pas de réseau, quota
/// atteint ≈ 20 requêtes/minute), on retombe sur le catalogue local.
Future<MusicSearchResult> searchMusic(String query) async {
  final q = query.trim();
  if (q.length < 2) return const MusicSearchResult([]);
  try {
    final uri = Uri.https('itunes.apple.com', '/search', {
      'term': q,
      'media': 'music',
      'entity': 'song',
      'limit': '30',
      'country': 'FR',
    });
    final r = await http.get(uri).timeout(const Duration(seconds: 7));
    if (r.statusCode != 200) throw Exception('HTTP ${r.statusCode}');
    final data = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
    final out = <Track>[];
    for (final raw in (data['results'] as List? ?? const [])) {
      final m = raw as Map<String, dynamic>;
      final title = (m['trackName'] as String?)?.trim();
      final artist = (m['artistName'] as String?)?.trim();
      if (title == null || artist == null || title.isEmpty) continue;
      final t = Track(
        title,
        artist,
        0,
        m['artworkUrl100'] as String?,
        m['primaryGenreName'] as String?,
      );
      if (out.any((x) => x.sameAs(t))) continue; // pas de doublons
      out.add(t);
    }
    if (out.isEmpty) return MusicSearchResult(searchLocal(q));
    return MusicSearchResult(out);
  } catch (_) {
    return MusicSearchResult(searchLocal(q), offline: true);
  }
}
