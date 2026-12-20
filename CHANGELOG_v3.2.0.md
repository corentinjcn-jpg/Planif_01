# v3.2.0
## Corrections
- **Courses** : quand l'organisateur baisse la limite d'un article (ex. 6 → 2), les quantités déjà annoncées
  sont réduites pour rester dans la limite (en retirant d'abord à ceux qui ramènent le plus). Plus de « 6/2 ».
  Les anciens totaux trop grands sont aussi ramenés à la limite à l'affichage.
- **Cartes d'accueil** (quand on rejoint une soirée) : la carte suivante est visible derrière, avec son contenu,
  et grandit pendant que la carte du dessus glisse.
- **Déconnexion** : l'écran Profil ne se rafraîchissait pas après la déconnexion (widget `const` qui n'écoutait pas
  l'état). Il se met maintenant à jour tout de suite ; la déconnexion vide aussi le compte localement.
- **Archives personnelles** : chaque participant (organisateur ou non) archive / désarchive de son côté, sans effet
  sur les autres (champ Firestore `arb.<uid>`). Archiver ne supprime plus les messages ; ils sont supprimés
  pour tout le monde 7 jours après la soirée (économie de place), comme avant pour l'archivage automatique.
## Nouveau
- APK : signature release (`android/app/build.gradle.kts`), workflow GitHub Actions `build-apk.yml`, `GUIDE_APK.md`.
- Bulle d'information au lancement (`lib/announcements.dart`, document Firestore `meta/announcement`).
- Terrain pour les notifications (rappel de soirée, chat) : `lib/notifications.dart`, `PLAN_SUITE.md`.
- `firestore.rules` : lecture publique de `meta/*` → **à republier dans la console Firebase**.
