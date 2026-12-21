# v3.3.0

## À faire après avoir récupéré cette version
1. **Republier `firestore.rules`** dans la console Firebase (Firestore › Règles › Publier) : une nouvelle
   collection `friendRequests` a été ajoutée. Sans ça, les demandes d'ami seront refusées.
2. `flutter pub get` (nouveau paquet : `flutter_local_notifications`), puis rebuild de l'APK.
   Sur Android, accepter la permission « notifications » au premier lancement.

## Nouveau
- **Thèmes de soirée (5)** : Rouge & orange (celui d'avant, par défaut), Bleu & blanc, Vert, Rose, Violet.
  Choix à la création de la soirée (aperçu en direct). Purement graphique : couleurs de la carte sur l'accueil
  et de la page de la soirée (boutons, onglets, bulles du chat, courses, playlist, fond). Champ Firestore `th`.
- **Amis avec demandes** : on « demande en ami », l'autre **accepte ou refuse**. Les amis sont enregistrés sur
  le compte (Firestore `friendRequests`) : plus de ré-ajout d'une personne déjà amie, et la liste suit le compte.
  Seuls les surnoms restent sur l'appareil.
  - Fiche d'un participant et liste des participants : « Demander en ami » / « Demande envoyée » / Accepter-Refuser.
  - Profil › Ami(e)s : demandes reçues (Accepter / Refuser), liste d'amis, historique des demandes avec le nom
    et « Acceptée » / « Refusée » / « En attente » (annulable).
- **Notifications** : toucher le logo en haut à gauche ouvre l'onglet des notifications (demandes reçues,
  réponses à tes demandes). « Pas de notification » quand il n'y en a pas.
  - Pastille rouge avec le nombre en blanc sur le logo (1, 2, 3…, « 9+ »), invisible à 0 ; elle disparaît quand on ouvre l'onglet.
  - Notification sur le téléphone pour chaque nouveauté (une seule fois chacune).

## Corrections
- Playlist › Parcourir par style : les titres affichent maintenant leur **pochette** (récupérée une fois par
  artiste, gardée en mémoire) ; l'icône de musique reste affichée en secours si pas de réseau.

## Limite connue
- Sans serveur, la notification téléphone arrive quand l'appli est ouverte ou encore active en arrière-plan, et
  au lancement suivant sinon. Une notification appli totalement fermée demande Firebase Cloud Functions
  (offre Blaze) : voir PLAN_SUITE.md.
- Les anciens « amis » de la v3.2 (gardés sur l'appareil) ne sont pas repris : il faut se redemander en ami.
