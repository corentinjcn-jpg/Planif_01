# Guide v2.5 : connexion Google (Chrome pour tester, puis APK)

## Ce qui change
- Profil : carte « Connecte-toi » → « Se connecter avec Google ». Une fois connecté : ton e-mail + « Se déconnecter / changer de compte ».
- Créer / rejoindre une soirée : si tu n'es pas connecté, une fenêtre te propose de te connecter.
- Firebase mémorise le compte : à la réouverture de l'appli, tu es déjà connecté (même compte, mêmes soirées).
- Tes soirées sont liées à ton compte Google, pas au téléphone : tu les retrouves sur un autre appareil.

## A. À faire UNE FOIS dans la console Firebase (obligatoire)
1. Console Firebase › **Authentication › Sign-in method › Google › Activer**.
   Choisis ton e-mail comme « e-mail d'assistance du projet » › **Enregistrer**.
2. (Facultatif) Désactive « Anonyme » : plus utilisé.
3. Firestore › Règles : rien à changer (le fichier `firestore.rules` reste le même).

## B. Tester dans Chrome
1. Remplace ton dossier par le projet v2.5, puis `flutter pub get`.
2. Lance avec un **port fixe** (sinon Chrome crée un nouveau « site » à chaque lancement et oublie la connexion) :
   ```
   flutter run -d chrome --web-port 5000
   ```
3. Profil › Se connecter avec Google. Ferme et relance : tu dois rester connecté.
4. Pour tester à 2 personnes : un 2e profil Chrome (ou une fenêtre de navigation privée sur `localhost:5000`) avec un AUTRE compte Google.
   Deux fenêtres du même navigateur partagent le même compte.

## C. Passer en APK (Android)
1. **Empreintes SHA** (obligatoires pour la connexion Google sur Android). Dans le dossier du projet :
   ```
   cd android
   .\gradlew signingReport
   ```
   Repère `Variant: debug` (et `release` si affiché) et copie **SHA1** et **SHA-256**.
   (Sans Gradle : `keytool -list -v -alias androiddebugkey -keystore %USERPROFILE%\.android\debug.keystore -storepass android -keypass android`)
2. Console Firebase › roue dentée › **Paramètres du projet** › **Vos applications** › application Android › **Ajouter une empreinte** : colle SHA-1, puis SHA-256.
   (Si l'application Android n'existe pas encore, relance d'abord `dart pub global run flutterfire_cli:flutterfire configure` avec **android** coché.)
3. Relance `flutterfire configure` (android + web coché) pour régénérer `google-services.json` avec ces empreintes.
4. Construis l'APK :
   ```
   flutter build apk --release
   ```
   Fichier : `build\app\outputs\flutter-apk\app-release.apk`. Envoie-le sur le téléphone (câble, Drive…) et installe-le
   (autoriser « sources inconnues »).
5. Note : l'APK « release » de Flutter est signé avec la clé de debug par défaut, donc les SHA de l'étape 1 suffisent.
   Si tu publies un jour sur le Play Store, il faudra ajouter les SHA de la clé de publication.
6. Sur Android, la connexion s'ouvre dans une fenêtre du navigateur puis revient dans l'appli : c'est normal.

## Dépannage
| Message | Solution |
|---|---|
| `operation-not-allowed` | Google pas activé (étape A.1). |
| `admin-restricted-operation` | Ancienne version (connexion anonyme). Utilise la v2.5. |
| `unauthorized-domain` (web) | Authentication › Settings › Domaines autorisés : ajoute le domaine utilisé (`localhost` y est déjà). |
| Android : erreur 10 / `developer_error` / connexion qui échoue | SHA-1/SHA-256 manquants ou `google-services.json` pas régénéré (étapes C.1 à C.3). |
| Tu es déconnecté à chaque lancement dans Chrome | Port différent à chaque fois : utilise `--web-port 5000`. |
