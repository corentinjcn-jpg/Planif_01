import 'dart:convert';
import 'package:http/http.dart' as http;
import 'models.dart';

/// Export de la playlist vers Deezer / Spotify / etc.
///
/// Principe : Deezer ne délivre plus de clés d'API et Spotify limite les
/// applis à 5 utilisateurs. On passe donc par Soundiiz, qui a déjà les accès :
///   1. l'appli envoie la liste des titres à l'API publique de Soundiiz
///      (gratuite, sans clé) ;
///   2. Soundiiz renvoie un lien d'import valable 24 h ;
///   3. l'utilisateur ouvre le lien, choisit Deezer ou Spotify, connecte son
///      compte chez Soundiiz et valide.
/// Aucun mot de passe ni clé ne passe par notre appli.

const soundiizImportUrl = 'https://soundiiz.com/go/import-playlist';

/// Limite de l'API Soundiiz : 1 à 200 titres par lien.
const soundiizMaxTracks = 200;

class ExportException implements Exception {
  ExportException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Une ligne par titre : « Artiste - Titre ».
String playlistAsText(List<Track> tracks) =>
    tracks.map((t) => '${t.artist} - ${t.title}').join('\n');

/// CSV (séparateur « , », texte entre guillemets) : Titre, Artiste.
String playlistAsCsv(List<Track> tracks) {
  String q(String s) => '"${s.replaceAll('"', '""')}"';
  final rows = <String>['Titre,Artiste'];
  for (final t in tracks) {
    rows.add('${q(t.title)},${q(t.artist)}');
  }
  return rows.join('\n');
}

/// Demande à Soundiiz un lien d'import pour [tracks] et le renvoie.
///
/// Doit être appelée depuis le téléphone de l'utilisateur (pas depuis un
/// serveur) : Soundiiz limite à 10 requêtes par minute et par adresse IP.
Future<String> createSoundiizLink(String playlistName, List<Track> tracks) async {
  if (tracks.isEmpty) throw ExportException('La playlist est vide.');
  final list = tracks.take(soundiizMaxTracks).toList();
  final body = jsonEncode({
    'title': playlistName.trim().isEmpty ? 'Playlist de soirée' : playlistName.trim(),
    'tracklist': [
      for (final t in list)
        {
          'title': t.title,
          'artists': t.artist.trim().isEmpty ? <String>[] : [t.artist.trim()],
        },
    ],
  });

  final http.Response r;
  try {
    r = await http
        .post(
          Uri.parse(soundiizImportUrl),
          headers: const {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: body,
        )
        .timeout(const Duration(seconds: 15));
  } catch (_) {
    throw ExportException('Impossible de joindre Soundiiz. Vérifie ta connexion.');
  }

  if (r.statusCode == 429) {
    throw ExportException('Trop de demandes. Réessaie dans une minute.');
  }
  if (r.statusCode < 200 || r.statusCode >= 300) {
    throw ExportException('Soundiiz a refusé la demande (code ${r.statusCode}).');
  }

  final link = _findLink(utf8.decode(r.bodyBytes));
  if (link == null) {
    throw ExportException('Réponse inattendue de Soundiiz (aucun lien reçu).');
  }
  return link;
}

/// Cherche le lien dans la réponse sans dépendre du nom exact du champ
/// (« url », « link », « importUrl »…) : on prend la première adresse https.
String? _findLink(String raw) {
  final text = raw.trim();
  if (text.startsWith('http')) return text;
  try {
    return _walk(jsonDecode(text));
  } catch (_) {
    return RegExp(r'https?://[^\s"<>]+').firstMatch(text)?.group(0);
  }
}

String? _walk(Object? node) {
  if (node is String) {
    return node.startsWith('http://') || node.startsWith('https://') ? node : null;
  }
  if (node is Map) {
    // Les champs les plus probables d'abord.
    for (final k in const ['url', 'link', 'importUrl', 'import_url', 'href']) {
      final v = _walk(node[k]);
      if (v != null) return v;
    }
    for (final v in node.values) {
      final found = _walk(v);
      if (found != null) return found;
    }
  }
  if (node is List) {
    for (final v in node) {
      final found = _walk(v);
      if (found != null) return found;
    }
  }
  return null;
}
