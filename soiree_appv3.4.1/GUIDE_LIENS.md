# Liens d'invitation cliquables

Le bouton « Copier le lien » donne maintenant `https://<ton-projet>.web.app/join/CODE`.
WhatsApp, SMS, etc. le rendent cliquable. Pour que ça marche il faut **héberger la version web de l'appli**
sur Firebase Hosting (gratuit). Une seule fois :

1. Installe Node.js puis : `npm install -g firebase-tools` et `firebase login`.
2. Dans le dossier de l'appli : `firebase init hosting` → choisis TON projet, dossier public `build/web`,
   « single-page app » = **oui**, ne remplace pas `firebase.json` si on te le demande (il est déjà prêt).
3. `flutter build web` puis `firebase deploy --only hosting`.
4. Dans la console Firebase › Authentication › Paramètres › Domaines autorisés : vérifie que
   `<ton-projet>.web.app` est bien dans la liste (la connexion Google en a besoin).

Résultat : cliquer sur le lien ouvre l'appli web, qui propose la connexion Google puis rejoint la soirée.

## Pour que le lien ouvre directement l'appli Android installée
1. Dans `android/app/src/main/AndroidManifest.xml`, remplace `VOTRE-PROJET.web.app` par ton vrai domaine.
2. Dans `web/.well-known/assetlinks.json`, remplace le SHA256 par celui de ta clé de signature
   (`keytool -list -v -keystore ta-cle.jks`, ligne « SHA256 »), puis refais l'étape 3 ci-dessus.
3. Réinstalle l'APK. Sans cette étape, le lien s'ouvre simplement dans le navigateur (ça marche quand même).
