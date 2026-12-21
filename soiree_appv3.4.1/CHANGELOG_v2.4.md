# v2.4
- Onglet Playlist refait : « Dans la playlist » (titres ajoutés, avec pochettes), « Propositions en attente »,
  état vide « Pas encore de musique ajoutée » avec le bouton « + Proposer un titre ».
- Recherche de titres tous styles : API iTunes Search (gratuite, sans clé) + catalogue de secours de 13 genres,
  raccourcis par style, ajout de plusieurs titres à la suite.
- Base de données Firebase (gratuite, optionnelle via `kUseFirebase` dans lib/config.dart) : soirées synchronisées,
  chat en direct, photos compressées, connexion anonyme. Voir GUIDE_FIREBASE.md et firestore.rules.
- Archivage : avertissement « tous les messages seront supprimés (pas les photos) » ; messages supprimés à
  l'archivage (manuel ou automatique) et à la suppression de la soirée.
- Nouveau : « Supprimer la soirée » (organisateur), prénom modifiable dans le profil.
- Dépendances : firebase_core, firebase_auth, cloud_firestore, image_picker, image (faire `flutter pub get`).
