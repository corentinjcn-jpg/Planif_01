# Guide : export de la playlist avec Soundiiz (v3.1.01)

## Faut-il une clé d'API ?
Non. L'API « Playlist Import » de Soundiiz est publique : pas de compte, pas de clé, pas d'abonnement.
- Adresse : `POST https://soundiiz.com/go/import-playlist`
- 1 à 200 titres par appel, lien d'import valable 24 h
- 10 requêtes par minute et par adresse IP (donc l'appel part du téléphone de l'utilisateur)
- Doc officielle : https://soundiiz.com/api/doc/public_import

## Étapes
1. Dézipper le projet, ouvrir un terminal dans le dossier, lancer `flutter pub get` (nouvelle dépendance `url_launcher`).
2. Tester l'API une fois à la main (depuis ton ordinateur) :

       curl -X POST https://soundiiz.com/go/import-playlist \
         -H "Content-Type: application/json" \
         -d '{"title": "Test Orga ça", "tracklist": [{"title": "Midnight City", "artists": ["M83"]}]}'

   Tu dois recevoir une réponse avec une adresse `https://soundiiz.com/...`. Ouvre-la dans ton navigateur,
   choisis Deezer, connecte ton compte : la playlist doit apparaître.
3. Vérifier le nom du champ du lien dans la réponse. Le code (`lib/playlist_export.dart`, fonction `_findLink`)
   prend la première adresse http(s) trouvée, donc ça marche quel que soit le nom, mais si la réponse
   change de forme, c'est là qu'il faut regarder.
4. Lancer l'appli (`flutter run`), ouvrir une soirée, onglet Playlist, ajouter quelques titres,
   toucher « Exporter » puis « Envoyer vers Deezer, Spotify… ».
5. Tester aussi : sans réseau (message d'erreur), liste vide (bouton grisé), plus de 200 titres.

## Si Soundiiz change ou ferme son API
Les boutons « Copier la liste » et « Copier au format CSV » restent disponibles. Le CSV s'importe dans
Tune My Music (« Upload file ») ou dans Soundiiz (« Import playlist » → « From File »).
