/// Réglages généraux de l'appli.
///
/// [kUseFirebase] = true : comptes Google + base de données Firebase (voir GUIDE_FIREBASE.md).
/// Mets `false` pour retrouver l'ancien mode « tout en mémoire ».
const bool kUseFirebase = true;

/// Adresse du site qui héberge l'appli web (liens d'invitation). Vide = automatique :
/// https://<id du projet Firebase>.web.app (Firebase Hosting, voir GUIDE_LIENS.md).
const String kInviteBaseUrl = '';

/// Soirées et amis fictifs pour tester l'appli. À laisser à `false` : l'appli démarre vide,
/// comme pour un vrai utilisateur (aucune soirée, il faut se connecter pour en créer).
const bool kDemoData = false;

// ---------- Économie d'espace (offre gratuite Firestore : 1 Gio) ----------

/// Nombre maximum de photos par soirée (≈ 100 Ko chacune → ≈ 8 Mo max).
const int kMaxPhotosPerParty = 80;

/// Côté le plus long d'une photo enregistrée, en pixels.
const double kPhotoMaxSide = 1080;

/// Qualité JPEG (0-100). 60 = bon compromis qualité / poids (≈ 80-150 Ko).
const int kPhotoQuality = 60;

/// Côté de la miniature affichée dans les grilles (≈ 5-8 Ko).
const int kThumbSide = 240;

/// Longueur maximale d'un message de chat.
const int kMaxMessageChars = 500;

/// Nombre de messages chargés (et lus = comptés) par fil de discussion.
const int kChatPageSize = 60;

// ---------- Prévu pour la suite (v3.2 : le terrain est prêt, voir PLAN_SUITE.md) ----------

/// Bulle d'annonce au lancement (mises à jour, changements, infos). Déjà active.
const bool kEnableAnnouncements = true;

/// Notifications (rappel de soirée, nouveaux messages). Mettre `true` une fois le service
/// branché dans lib/notifications.dart (voir PLAN_SUITE.md).
const bool kEnableNotifications = true;

/// Rappels de soirée prévus : combien de temps AVANT la soirée on prévient.
const List<Duration> kPartyReminderOffsets = [
  Duration(days: 1),
  Duration(hours: 3),
];

/// « Nouveautés » affichées une seule fois après une mise à jour (en plus de l'annonce
/// envoyée à distance). Changer [kWhatsNewId] pour la montrer à nouveau.
const String kWhatsNewId = 'v3.5.0';
const String kWhatsNewTitle = 'Nouveautés de la version 3.5.0';
const String kWhatsNewBody =
    '• Notifications : messages (une seule par soirée, « 9+ » au-delà de 9), invitations à une soirée, rappels la veille et quelques heures avant, « ramène quelque chose » et « note la soirée ».\n'
    '• Les réponses aux demandes d\'ami disparaissent après 24 h, et tu peux effacer les notifications vues.\n'
    '• Invite un ami à une soirée depuis l\'onglet Infos.\n'
    '• Historique de ce que tu as ramené : « Voir plus ».\n'
    '• Le thème est facultatif, QR code et scan fonctionnels, photo ou appareil photo.';
