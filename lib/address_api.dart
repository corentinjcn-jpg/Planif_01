import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;

/// Autocomplétion d'adresses via l'API publique « Adresse » (api-adresse.data.gouv.fr,
/// gratuite, sans clé, adresses françaises). En cas d'erreur / hors-ligne : liste vide.
Future<List<String>> fetchAddresses(String query) async {
  final q = query.trim();
  if (q.length < 3) return const [];
  try {
    final uri = Uri.https('api-adresse.data.gouv.fr', '/search/',
        {'q': q, 'limit': '5', 'autocomplete': '1'});
    final res = await http.get(uri).timeout(const Duration(seconds: 4));
    if (res.statusCode != 200) return const [];
    final data = jsonDecode(utf8.decode(res.bodyBytes));
    final out = <String>[];
    final feats = data is Map ? data['features'] : null;
    if (feats is List) {
      for (final f in feats) {
        final props = f is Map ? f['properties'] : null;
        final label = props is Map ? props['label'] : null;
        if (label is String && label.isNotEmpty) out.add(label);
      }
    }
    return out;
  } catch (_) {
    return const [];
  }
}
