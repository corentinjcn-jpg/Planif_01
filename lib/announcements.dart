import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'config.dart';
import 'theme/app_theme.dart';

/// Bulle d'information affichée au lancement : mises à jour, changements, infos.
///
/// Deux sources, affichées une seule fois chacune par appareil :
///  1. à distance : document Firestore `meta/announcement`
///     { active: true, id: "2026-12-noel", title: "…", body: "…", button: "OK" }
///     → tu le modifies dans la console Firebase, sans publier de nouvelle appli ;
///  2. local : les « Nouveautés » de la version (config.dart : kWhatsNew*).
class Announcement {
  const Announcement(this.id, this.title, this.body, {this.button = 'OK'});
  final String id;
  final String title;
  final String body;
  final String button;
}

const _seenKey = 'seen_announcements';

Future<Set<String>> _seen() async {
  try {
    final sp = await SharedPreferences.getInstance();
    return (sp.getStringList(_seenKey) ?? const <String>[]).toSet();
  } catch (_) {
    return <String>{};
  }
}

Future<void> _markSeen(String id) async {
  try {
    final sp = await SharedPreferences.getInstance();
    final s = (sp.getStringList(_seenKey) ?? <String>[]).toSet()..add(id);
    await sp.setStringList(_seenKey, s.toList());
  } catch (_) {}
}

Future<Announcement?> _remote() async {
  if (!kUseFirebase) return null;
  try {
    final d = await FirebaseFirestore.instance
        .collection('meta')
        .doc('announcement')
        .get()
        .timeout(const Duration(seconds: 5));
    final m = d.data();
    if (m == null || m['active'] != true) return null;
    final id = (m['id'] as String?) ?? '';
    final title = (m['title'] as String?) ?? '';
    if (id.isEmpty || title.isEmpty) return null;
    return Announcement(id, title, (m['body'] as String?) ?? '',
        button: (m['button'] as String?) ?? 'OK');
  } catch (_) {
    return null; // pas de réseau, règles non publiées… : on ignore, l'appli démarre quand même
  }
}

/// Affiche (au plus) une bulle : l'annonce à distance si elle est nouvelle, sinon les nouveautés.
Future<void> maybeShowAnnouncement(BuildContext context) async {
  if (!kEnableAnnouncements) return;
  final seen = await _seen();
  Announcement? a = await _remote();
  if (a != null && seen.contains(a.id)) a = null;
  if (a == null && !seen.contains(kWhatsNewId)) {
    a = const Announcement(kWhatsNewId, kWhatsNewTitle, kWhatsNewBody, button: 'Super !');
  }
  if (a == null || !context.mounted) return;
  final ann = a;
  await _markSeen(ann.id);
  if (!context.mounted) return;
  final tt = Theme.of(context).textTheme;
  await showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      icon: const Icon(Icons.campaign_outlined, color: AppColors.accentText),
      title: Text(ann.title, textAlign: TextAlign.center),
      content: SingleChildScrollView(child: Text(ann.body, style: tt.bodyMedium)),
      actions: [
        FilledButton(onPressed: () => Navigator.pop(ctx), child: Text(ann.button)),
      ],
    ),
  );
}

DocumentReference<Map<String, dynamic>> get _doc =>
    FirebaseFirestore.instance.collection('meta').doc('announcement');

/// Appli déjà ouverte : affiche tout de suite un nouveau pop-up envoyé par l'admin.
StreamSubscription<dynamic> watchAnnouncements(BuildContext context) {
  var busy = false; // évite deux fenêtres si Firestore prévient deux fois
  return _doc.snapshots().listen((d) async {
    if (busy || d.data()?['active'] != true || !context.mounted) return;
    busy = true;
    try {
      await maybeShowAnnouncement(context);
    } finally {
      busy = false;
    }
  }, onError: (Object e) => debugPrint('annonce : $e'));
}

/// Réservé à l'admin (vérifié par firestore.rules).
Future<void> sendAnnouncement(String title, String body) async {
  final id = 'admin-${DateTime.now().millisecondsSinceEpoch}';
  await _markSeen(id); // pas de pop-up sur l'appareil qui l'envoie
  await _doc.set({'active': true, 'id': id, 'title': title, 'body': body, 'button': 'OK'});
}

Future<void> removeAnnouncement() => _doc.set({'active': false});
