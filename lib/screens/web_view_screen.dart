import 'package:url_launcher/url_launcher.dart';

/// Ouvre [link] dans le vrai navigateur du téléphone, affiché par-dessus l'appli
/// (Chrome Custom Tabs sur Android, Safari intégré sur iPhone). Sur Windows / web : nouvel
/// onglet ou navigateur par défaut.
///
/// Plus de WebView : la connexion aux services de musique y échoue souvent (Google refuse
/// les pages intégrées, fenêtres de connexion et cookies mal gérés).
/// Retourne false si rien n'a pu s'ouvrir.
Future<bool> openWebLink(String link) async {
  final uri = Uri.parse(link);
  try {
    if (await launchUrl(uri, mode: LaunchMode.inAppBrowserView)) return true;
  } catch (_) {
    // Pas de navigateur intégré disponible : on essaie le navigateur normal.
  }
  try {
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    return false;
  }
}
