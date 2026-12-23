import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'config.dart';
import 'inbox.dart';
import 'models.dart';
import 'notifications.dart';

/// Notifications affichées sur le téléphone (Android / iOS).
///
/// - Demandes d'ami, invitations : affichées dès qu'elles arrivent (appli ouverte ou active).
/// - Messages : UNE notification par soirée, mise à jour avec le nombre de messages non lus.
/// - Rappels de soirée : PROGRAMMÉS sur le téléphone, ils sonnent même appli fermée
///   (la veille, quelques heures avant, « ramène quelque chose », « note ta soirée »).
///
/// Pour recevoir un message appli TOTALEMENT fermée, il faudrait un petit serveur
/// (Firebase Cloud Functions, offre payante « Blaze ») : voir PLAN_SUITE.md.
class LocalNotificationService implements NotificationService {
  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  static const _reminderPayload = 'reminder';

  static const _social = NotificationDetails(
    android: AndroidNotificationDetails(
      icon: '@drawable/ic_stat',
      'planif_social',
      'Amis et invitations',
      channelDescription: 'Demandes d\'ami, réponses et invitations à une soirée',
      importance: Importance.high,
      priority: Priority.high,
    ),
    iOS: DarwinNotificationDetails(),
  );

  static const _chat = NotificationDetails(
    android: AndroidNotificationDetails(
      icon: '@drawable/ic_stat',
      'planif_chat',
      'Messages des soirées',
      channelDescription: 'Nouveaux messages (une notification par soirée)',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
      onlyAlertOnce: true, // la notification se met à jour sans resonner à chaque message
    ),
    iOS: DarwinNotificationDetails(),
  );

  static const _reminders = NotificationDetails(
    android: AndroidNotificationDetails(
      icon: '@drawable/ic_stat',
      'planif_reminders',
      'Rappels de soirée',
      channelDescription: 'Rappels avant la soirée, à ramener quelque chose, noter la soirée',
      importance: Importance.high,
      priority: Priority.high,
    ),
    iOS: DarwinNotificationDetails(),
  );

  @override
  Future<void> init() async {
    // Pas de notifications système sur le web / ordinateur : l'onglet de l'appli suffit.
    final p = defaultTargetPlatform;
    if (kIsWeb || (p != TargetPlatform.android && p != TargetPlatform.iOS)) return;
    tzdata.initializeTimeZones();
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@drawable/ic_stat'),
      iOS: DarwinInitializationSettings(),
    );
    await _plugin.initialize(
      settings,
      onDidReceiveNotificationResponse: (r) {
        final p = r.payload;
        if (p != null && p.startsWith('chat:')) onChatNotificationTap?.call(p.substring(5));
      },
    );
    await _plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
    _ready = true;
  }

  @override
  Future<void> showInfo({required int id, required String title, required String body}) async {
    if (!_ready) return;
    await _plugin.show(id, title, body, _social);
  }

  @override
  Future<void> showChatSummary({required Party party, required int unread}) async {
    if (!_ready) return;
    // même identifiant pour toute la soirée : la notification est remplacée, pas empilée
    await _plugin.show(party.id.hashCode & 0x7fffffff, party.name, unreadLabel(unread), _chat,
        payload: 'chat:${party.id}');
  }

  /// Identifiant d'un rappel : 4 emplacements par soirée (0, 1 = avant la soirée,
  /// 2 = ramener quelque chose, 3 = noter la soirée).
  int _rid(Party p, int slot) => (p.id.hashCode & 0x1fffffff) * 4 + slot;

  Future<void> _schedule(int id, DateTime when, String title, String body) async {
    if (!when.isAfter(DateTime.now().add(const Duration(seconds: 30)))) return;
    await _plugin.zonedSchedule(
      id,
      title,
      body,
      tz.TZDateTime.from(when, tz.UTC), // un instant précis, indépendant du fuseau
      _reminders,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: _reminderPayload,
    );
  }

  @override
  Future<void> syncPartyReminders(List<Party> myParties, String meId) async {
    if (!_ready) return;
    // on efface les anciens rappels (et eux seulement), puis on reprogramme selon l'état actuel
    final pending = await _plugin.pendingNotificationRequests();
    for (final r in pending) {
      if (r.payload == _reminderPayload) await _plugin.cancel(r.id);
    }
    final now = DateTime.now();
    for (final p in myParties) {
      if (!p.isMember(meId)) continue;
      final hasItems = p.items.isNotEmpty;
      final broughtNothing =
          hasItems && p.items.every((it) => (it.brought[meId] ?? 0) == 0);
      final hh = p.date.hour.toString().padLeft(2, '0');
      final mm = p.date.minute.toString().padLeft(2, '0');

      // Rappels avant la soirée (config.dart) : par défaut la veille et 3 h avant.
      for (var i = 0; i < kPartyReminderOffsets.length && i < 2; i++) {
        final off = kPartyReminderOffsets[i];
        final String body;
        if (off.inHours >= 12) {
          body = broughtNothing
              ? '« ${p.name} » c\'est demain à $hh:$mm. Tu n\'as encore rien ramené : '
                  'choisis quelque chose dans l\'onglet Courses.'
              : '« ${p.name} » c\'est demain à $hh:$mm !';
        } else {
          body = '« ${p.name} » commence dans ${off.inHours} h (à $hh:$mm).';
        }
        await _schedule(_rid(p, i), p.date.subtract(off), 'Bientôt la soirée', body);
      }

      // « Ramène quelque chose » : 2 jours avant, seulement si je n'ai encore rien pris.
      if (broughtNothing) {
        await _schedule(
          _rid(p, 2),
          p.date.subtract(const Duration(days: 2)),
          'Tu viens les mains vides ?',
          'Pour « ${p.name} », personne n\'a encore noté ce que tu ramènes. Jette un œil à l\'onglet Courses.',
        );
      }

      // « Note la soirée » : le lendemain, seulement si je ne l'ai pas encore notée.
      if (p.ratings[meId] == null && p.date.add(const Duration(days: 5)).isAfter(now)) {
        await _schedule(
          _rid(p, 3),
          p.date.add(const Duration(days: 1)),
          'Comment était la soirée ?',
          'Tu n\'as pas encore noté « ${p.name} ». Ça prend 5 secondes !',
        );
      }
    }
  }

  @override
  Future<void> cancelAll() async {
    if (!_ready) return;
    await _plugin.cancelAll();
  }
}
