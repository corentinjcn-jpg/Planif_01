# Ce qui est prévu pour la suite (le terrain est déjà prêt dans le code)

## 1. Bulle d'information au lancement — déjà active (v3.2)
- `lib/announcements.dart`, affichée après l'écran d'ouverture, une seule fois par annonce.
- **À distance** : dans la console Firebase › Firestore, crée le document `meta/announcement` :
  `active` (booléen) = true · `id` (texte, change à chaque nouvelle annonce) · `title` · `body` · `button` (facultatif).
  Pour couper : `active` = false.
- **Local** : « Nouveautés » de la version dans `lib/config.dart` (`kWhatsNew*`).

## 2. Notification « rappel de soirée » — à brancher
Déjà en place : `lib/notifications.dart` (interface `NotificationService` + service vide), appel à
`syncPartyReminders` dans `app_state.dart` (à chaque changement de mes soirées), `cancelAll` à la déconnexion,
`kPartyReminderOffsets` (3 jours, 1 jour, 3 h avant) et `kEnableNotifications` dans `config.dart`.
Reste à faire :
1. Ajouter `flutter_local_notifications` (+ `timezone`) dans `pubspec.yaml`.
2. Écrire `LocalNotificationService implements NotificationService` : `init()` (canal Android + permission),
   `syncPartyReminders()` = annuler puis reprogrammer un rappel par soirée à venir et par décalage.
3. Android 13+ : permission `POST_NOTIFICATIONS` dans `AndroidManifest.xml`.
4. Dans `notifications.dart` : `NotificationService notifications = LocalNotificationService();`
   et `kEnableNotifications = true`.

## 3. Notification de chat — à brancher
Appli ouverte : appeler `notifications.showChatMessage(...)` quand un message d'une autre personne arrive.
Appli fermée : il faut des notifications « push » (`firebase_messaging` + une Cloud Function qui écoute les
nouveaux messages ; demande le forfait Blaze de Firebase). À prévoir : sauvegarder le jeton FCM de chaque
téléphone dans le document de la soirée ou dans `users/{uid}`.
