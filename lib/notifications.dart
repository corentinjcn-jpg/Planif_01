import 'models.dart';

/// Notifications : le TERRAIN est prêt, le service réel viendra dans un second temps.
///
/// Deux types prévus :
///  - rappel de soirée (dans quelques jours, la veille, quelques heures avant) ;
///  - notification de chat (nouveau message dans une soirée).
///
/// Aujourd'hui [notifications] est un service « vide » : l'appli appelle déjà les bons
/// endroits (voir app_state.dart et main.dart), il suffira d'écrire une classe qui
/// implémente [NotificationService] (flutter_local_notifications pour les rappels,
/// firebase_messaging pour le chat quand l'appli est fermée) puis de la mettre ici.
/// Pas à pas : PLAN_SUITE.md.
abstract class NotificationService {
  /// Démarrage : permission, canaux Android, etc.
  Future<void> init();

  /// À appeler dès que la liste de mes soirées change : (re)programme les rappels
  /// (config.dart : kPartyReminderOffsets) et annule ceux des soirées disparues.
  Future<void> syncPartyReminders(List<Party> myParties, String meId);

  /// Un nouveau message de chat est arrivé (appli ouverte ou en arrière-plan).
  Future<void> showChatMessage({
    required Party party,
    required ChatThread thread,
    required String authorName,
    required String text,
  });

  /// Déconnexion : on annule tout ce qui était programmé pour ce compte.
  Future<void> cancelAll();
}

class NoopNotificationService implements NotificationService {
  const NoopNotificationService();
  @override
  Future<void> init() async {}
  @override
  Future<void> syncPartyReminders(List<Party> myParties, String meId) async {}
  @override
  Future<void> showChatMessage(
      {required Party party,
      required ChatThread thread,
      required String authorName,
      required String text}) async {}
  @override
  Future<void> cancelAll() async {}
}

/// Le service utilisé par l'appli. Remplacer par la vraie implémentation plus tard.
NotificationService notifications = const NoopNotificationService();
