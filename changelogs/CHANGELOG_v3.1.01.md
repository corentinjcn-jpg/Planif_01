# v3.1.01
- Export de la playlist : le bouton « Exporter » ouvre une feuille avec
  - « Envoyer vers Deezer, Spotify… » : l'appli demande un lien d'import à l'API publique de Soundiiz
    (gratuite, sans clé), l'ouvre dans le navigateur, et l'utilisateur choisit son service et valide ;
  - « Copier la liste » (Artiste - Titre, une ligne par titre) ;
  - « Copier au format CSV » (Titre, Artiste).
- Limites de Soundiiz gérées : 200 titres maximum par lien, 10 requêtes par minute (message clair en cas de « trop de demandes »).
- Nouvelle dépendance : `url_launcher` → lancer `flutter pub get`.
- Android : ajout d'une entrée `<queries>` (ouverture des liens https) dans AndroidManifest.xml.
- Numéro de version dans pubspec.yaml : 3.1.1+7 (Flutter normalise « 3.1.01 » en « 3.1.1 »).
- Nouveaux fichiers : `lib/playlist_export.dart`, `lib/screens/export_sheet.dart`, `GUIDE_EXPORT_SOUNDIIZ.md`.
