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

// ---------------------------------------------------------------------------
//  Pochettes pour le catalogue local (parcourir par style)
// ---------------------------------------------------------------------------

/// artiste (clé simplifiée) -> { titre (clé simplifiée) -> pochette, '*' -> pochette de l'artiste }
final Map<String, Map<String, String>> _artCache = {};

String _key(String s) => s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9à-ÿ]'), '');

Future<void> _loadArtistArt(String artist) async {
  final ak = _key(artist);
  if (ak.isEmpty || _artCache.containsKey(ak)) return;
  try {
    final uri = Uri.https('itunes.apple.com', '/search', {
      'term': artist,
      'media': 'music',
      'entity': 'song',
      'limit': '25',
      'country': 'FR',
    });
    final r = await http.get(uri).timeout(const Duration(seconds: 6));
    if (r.statusCode != 200) return; // pas de cache : on réessaiera plus tard
    final data = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
    final map = <String, String>{};
    for (final raw in (data['results'] as List? ?? const [])) {
      final m = raw as Map<String, dynamic>;
      final url = m['artworkUrl100'] as String?;
      final name = (m['artistName'] as String?) ?? '';
      final title = (m['trackName'] as String?) ?? '';
      if (url == null || title.isEmpty) continue;
      final nk = _key(name);
      if (!nk.contains(ak) && !ak.contains(nk)) continue; // un autre artiste
      map.putIfAbsent(_key(title), () => url);
      map.putIfAbsent('*', () => url);
    }
    _artCache[ak] = map;
  } catch (_) {
    // hors-ligne : les titres gardent leur icône de musique
  }
}

/// Ajoute la pochette aux titres du catalogue local (qui n'en ont pas) en interrogeant
/// iTunes une seule fois par artiste (résultat gardé en mémoire). Sans réseau, les titres
/// sont renvoyés tels quels et affichent l'icône de musique.
Future<List<Track>> withArtwork(List<Track> tracks) async {
  final artists = {for (final t in tracks) if (t.artwork == null) t.artist};
  await Future.wait([for (final a in artists) _loadArtistArt(a)]);
  return [
    for (final t in tracks)
      if (t.artwork != null)
        t
      else
        Track(t.title, t.artist, t.popularity, _artFor(t), t.genre),
  ];
}

String? _artFor(Track t) {
  final m = _artCache[_key(t.artist)];
  if (m == null) return null;
  final tk = _key(t.title);
  final exact = m[tk];
  if (exact != null) return exact;
  for (final e in m.entries) {
    if (e.key == '*') continue;
    if (tk.isNotEmpty && (e.key.contains(tk) || tk.contains(e.key))) return e.value;
  }
  return m['*']; // à défaut, la pochette d'un autre titre du même artiste
}
