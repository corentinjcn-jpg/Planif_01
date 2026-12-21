import 'models.dart';

/// Notifications : le TERRAIN est prêt, le service réel viendra dans un second temps.
///
/// Deux types prévus :
///  - rappels de soirée (la veille, quelques heures avant, « ramène quelque chose », « note la soirée ») ;
///  - notification de chat (nouveaux messages d'une soirée, une seule par soirée).
///
/// Aujourd'hui [notifications] est un service « vide » : l'appli appelle déjà les bons
/// endroits (voir app_state.dart et main.dart), il suffira d'écrire une classe qui
/// implémente [NotificationService] (flutter_local_notifications pour les rappels,
/// firebase_messaging pour le chat quand l'appli est fermée) puis de la mettre ici.
/// Pas à pas : PLAN_SUITE.md.
/// Appelé quand on touche la notification d'un message : ouvre la soirée sur l'onglet Chat
/// (branché dans main.dart).
void Function(String partyId)? onChatNotificationTap;

abstract class NotificationService {
  /// Démarrage : permission, canaux Android, etc.
  Future<void> init();

  /// À appeler dès que la liste de mes soirées change : (re)programme les rappels
  /// (config.dart : kPartyReminderOffsets) et annule ceux des soirées disparues.
  Future<void> syncPartyReminders(List<Party> myParties, String meId);

  /// Nouveaux messages dans une soirée. UNE seule notification par soirée (elle se met à jour
  /// avec le nombre de messages non lus) : jamais une par personne ni par message.
  Future<void> showChatSummary({required Party party, required int unread});

  /// Notification immédiate sur le téléphone (demande d'ami, réponse à une demande…).
  Future<void> showInfo({required int id, required String title, required String body});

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
  Future<void> showChatSummary({required Party party, required int unread}) async {}
  @override
  Future<void> showInfo({required int id, required String title, required String body}) async {}
  @override
  Future<void> cancelAll() async {}
}

/// Le service utilisé par l'appli. Remplacer par la vraie implémentation plus tard.
NotificationService notifications = const NoopNotificationService();
