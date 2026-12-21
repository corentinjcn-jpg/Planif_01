import 'package:firebase_core/firebase_core.dart';
import 'app_state.dart';
import 'config.dart';

/// Liens d'invitation : https://<ton-projet>.web.app/join/CODE
///
/// Le lien est cliquable partout (WhatsApp, SMS…). Il ouvre l'appli installée sur Android
/// (liens d'application, voir GUIDE_LIENS.md) ou, à défaut, la version web de l'appli
/// hébergée sur Firebase Hosting, qui rejoint la soirée toute seule.
String inviteBaseUrl() {
  if (kInviteBaseUrl.isNotEmpty) return kInviteBaseUrl;
  try {
    return 'https://${Firebase.app().options.projectId}.web.app';
  } catch (_) {
    return '';
  }
}

/// Le lien à partager pour une soirée (ou juste le code si on ne connaît pas le site).
String inviteLink(String code) {
  final base = inviteBaseUrl();
  return base.isEmpty ? code : '$base/join/$code';
}

/// Extrait le code d'un lien reçu (https://…/join/CODE, …?join=CODE, soiree://join/CODE).
String? inviteCodeFromUri(Uri u) {
  final q = u.queryParameters['join'];
  if (q != null && q.isNotEmpty) return q.toUpperCase();
  final segs = u.pathSegments.where((s) => s.isNotEmpty).toList();
  final i = segs.indexOf('join');
  if (i >= 0 && i + 1 < segs.length) return segs[i + 1].toUpperCase();
  if (u.scheme == 'soiree' && u.host == 'join' && segs.isNotEmpty) return segs.first.toUpperCase();
  final m = RegExp(r'join[=/]([A-Za-z0-9]+)').firstMatch(u.fragment);
  return m?.group(1)?.toUpperCase();
}

/// Appelé quand l'appli reçoit un lien : le code est gardé puis utilisé par l'accueil.
void handleInviteUri(Uri u) {
  final code = inviteCodeFromUri(u);
  if (code != null) appState.receiveInviteCode(code);
}
