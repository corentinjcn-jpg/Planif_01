# Publier Planif en APK (installable sur n'importe quel téléphone Android)

Tous les téléphones qui installent cet APK utilisent **le même projet Firebase** :
même système de connexion Google, même base de données → tout le monde est lié.
Le build se fait dans le cloud de GitHub, tu n'as rien à installer (ni Flutter, ni Android Studio).

## Une seule fois

### 1. Le vrai fichier Firebase
Le `lib/firebase_options.dart` du zip est un fichier **temporaire**. Lance `flutterfire configure`
(voir GUIDE_FIREBASE.md, étape 5) pour le remplacer par le vrai, et garde-le dans le dépôt
(les clés qu'il contient ne sont pas secrètes : c'est `firestore.rules` qui protège les données).
Ne change pas `applicationId` (`com.example.soiree_app`) : il est lié à ton projet Firebase.

### 2. Créer ta clé de signature (à garder PRECIEUSEMENT)
```
keytool -genkey -v -keystore planif-release.jks -keyalg RSA -keysize 2048 -validity 10000 -alias planif
```
Sauvegarde `planif-release.jks` et ses mots de passe (cloud perso, clé USB…).
**Si tu la perds, plus personne ne pourra mettre à jour l'appli** (il faudrait désinstaller / réinstaller).
Ne la publie jamais (déjà exclue par `.gitignore`).

Récupère ses empreintes et ajoute **SHA-1 et SHA-256** dans Firebase Console › Paramètres du projet ›
ton appli Android (la connexion Google en dépend potentiellement) :
```
keytool -list -v -keystore planif-release.jks -alias planif
```

### 3. Donner la clé à GitHub
Transforme la clé en texte : `base64 -w0 planif-release.jks` (Mac : `base64 -i planif-release.jks`).
Sur GitHub : dépôt › Settings › Secrets and variables › Actions › New repository secret :

| Nom | Valeur |
|---|---|
| `ANDROID_KEYSTORE_BASE64` | le texte base64 |
| `ANDROID_KEYSTORE_PASSWORD` | mot de passe du keystore |
| `ANDROID_KEY_ALIAS` | `planif` |
| `ANDROID_KEY_PASSWORD` | mot de passe de la clé |

### 4. Publier les règles Firestore
Copie `firestore.rules` dans Firebase Console › Firestore › Règles › Publier
(nouveauté : lecture publique de `meta/announcement` pour la bulle d'info).

## À chaque nouvelle version
1. Dans `pubspec.yaml`, augmente `version:` (ex. `3.2.1+9`).
2. Envoie le code sur GitHub puis :
   ```
   git tag v3.2.1
   git push --tags
   ```
3. Onglet **Actions** : « Build APK » tourne (~5-8 min). L'APK arrive dans **Releases**.

Lien de téléchargement qui ne change jamais (pour le futur site) :
`https://github.com/<ton-compte>/<ton-depot>/releases/latest/download/planif.apk`
(le dépôt doit être **public** pour que tout le monde puisse télécharger ; sinon crée un dépôt public
séparé qui ne sert qu'aux Releases.)

## Installer sur un téléphone
Télécharger `planif.apk` › l'ouvrir › autoriser « installer des applis inconnues » pour le navigateur.
Android peut afficher un avertissement Play Protect (appli hors Play Store) : « Installer quand même ».

## Build en local (si tu as Flutter)
Crée `android/key.properties` :
```
storeFile=C:/chemin/planif-release.jks
storePassword=…
keyAlias=planif
keyPassword=…
```
puis `flutter build apk --release` → `build/app/outputs/flutter-apk/app-release.apk`.

## Bon à savoir
- Offre gratuite Firebase : 1 Gio de stockage, 50 000 lectures/jour. Avec beaucoup d'utilisateurs, surveille
  la console Firebase (les photos pèsent vite).
- La connexion Google sans cloud Firebase ne marche pas hors-ligne : c'est normal.
