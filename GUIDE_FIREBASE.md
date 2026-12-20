# Connecter Planif à Firebase (100 % gratuit, sans carte bancaire)

## Ce qui est gratuit… et ce qui ne l'est plus

| Service Firebase | Plan gratuit « Spark » | Utilisé ? |
|---|---|---|
| **Authentication** (connexion anonyme) | oui | oui |
| **Firestore** (base de données) | 1 Gio stocké, 50 000 lectures / jour, 20 000 écritures / jour, 20 000 suppressions / jour | oui : tout |
| **Cloud Storage** (fichiers/photos) | **NON** : exige le plan payant Blaze (carte bancaire) | non |
| Cloud Functions / TTL Firestore | **NON** : exigent la facturation | non |

C'est pour ça que **les photos sont stockées dans Firestore**, très compressées,
et que **la suppression des messages est faite par l'appli** (pas par un robot serveur).

## Comment l'appli économise la place

- Messages : 3 champs seulement (auteur, texte, date), 500 caractères max ≈ 100-150 octets.
  100 000 messages ≈ 15 Mo. Et ils sont **supprimés à l'archivage** ou à la suppression de la soirée.
- Photos : réduites à 1080 px, JPEG qualité 60 → ≈ 80-150 Ko, + miniature de 240 px ≈ 6 Ko.
  **1 Gio ≈ 8 000 à 10 000 photos** au total. Limite de 80 photos par soirée (réglable dans `lib/config.dart`).
- Les photos **restent** quand la soirée est archivée. Elles ne sont supprimées que si l'organisateur supprime la soirée.
- Une soirée = un seul petit document (infos, membres, courses, playlist, notes).
- Chat : on ne charge que les 60 derniers messages d'un fil.
- Album : les photos d'une soirée ne sont lues que quand on ouvre sa section.

## Étapes

### 1. Créer le projet Firebase
1. Va sur https://console.firebase.google.com (compte Google).
2. **Ajouter un projet** → nom : `planif` → désactive Google Analytics (inutile) → **Créer**.
3. Reste sur le plan **Spark** (gratuit). Ne clique jamais sur « Passer au plan Blaze ».

### 2. Activer la connexion Google
(Voir GUIDE_V2.5.md : c'est la connexion utilisée depuis la v2.5, la connexion anonyme n'est plus nécessaire.)

### 3. Créer la base Firestore
1. Menu **Build › Firestore Database › Créer une base de données**.
2. Emplacement : **eur3 (Europe)** (impossible à changer ensuite).
3. Mode : **production** (les règles à l'étape 4 donnent les bons accès).

### 4. Coller les règles de sécurité
1. Firestore › onglet **Règles**.
2. Efface tout, colle le contenu du fichier **`firestore.rules`** (à la racine du projet) → **Publier**.

### 5. Installer les outils (une seule fois, sur ton PC)
```bash
npm install -g firebase-tools
firebase login
dart pub global activate flutterfire_cli
```
(Node.js est nécessaire pour la 1re commande : https://nodejs.org)

### 6. Relier l'appli au projet
Dans le dossier du projet (`soiree_appv2.4`) :
```bash
flutter pub get
flutterfire configure
```
- Choisis ton projet `planif`.
- Coche les plateformes que tu utilises (**android**, **ios**, **web**).
- La commande **remplace** `lib/firebase_options.dart` par le vrai fichier.

### 7. Activer le mode Firebase
Dans `lib/config.dart` :
```dart
const bool kUseFirebase = true;
```

### 8. Lancer
```bash
flutter run
```
Teste sur **Android** ou **Chrome** (le plus fiable avec Firebase).
Le test sur Windows (fenêtre de bureau) est possible mais la 1re compilation est très longue et plus fragile.

À la 1re ouverture, l'appli demande ton **prénom** (modifiable ensuite dans Profil).

### 9. Tester pour de bon
1. Appareil A : crée une soirée → note le code à 6 caractères.
2. Appareil B (ou autre navigateur) : onglet Rejoindre → saisis le code.
3. Écrivez-vous dans le Chat : les messages arrivent en direct.
4. Ajoutez des photos (Accueil › Album › « Ajouter des photos »).
5. Sur A : glisse la soirée (si elle est passée) pour l'archiver → l'avertissement s'affiche → confirme →
   les messages disparaissent, les photos restent.

### 10. Surveiller la consommation
Console Firebase › Firestore › onglet **Utilisation** : tu vois lectures / écritures / stockage du jour.
Si tu approches des limites, baisse `kMaxPhotosPerParty` ou `kPhotoQuality` dans `lib/config.dart`.

## Dépannage

| Message | Cause / solution |
|---|---|
| `permission-denied` | Règles non publiées (étape 4) ou connexion anonyme non activée (étape 2). |
| `Firebase n'est pas configuré` | `flutterfire configure` pas lancé (étape 6). |
| Erreur Gradle `minSdkVersion` | Déjà réglé à 23 dans `android/app/build.gradle.kts`. |
| Les photos n'apparaissent pas | Accepter l'accès aux photos ; vérifier que la soirée n'a pas atteint 80 photos. |
| Recherche de musique vide | Pas de réseau → catalogue de secours ; iTunes limite à ≈ 20 requêtes / minute. |

## Limites connues (v2.4)

- **Identité** : la connexion est anonyme. Si l'appli est désinstallée ou les données effacées, l'utilisateur
  perd son identité et son accès à ses soirées. Prévoir plus tard une vraie connexion (Google / e-mail) :
  Firebase permet de « lier » le compte anonyme sans rien perdre.
- **Adresse masquée** : elle est cachée par l'appli, pas par la base (un utilisateur technique pourrait la lire).
- **Modifications simultanées** : si deux personnes modifient exactement la même rubrique (ex. deux votes
  sur le même titre à la même seconde), la dernière écriture gagne.
- **Archivage automatique (7 jours)** : sans robot serveur gratuit, les messages sont effacés dès qu'un membre
  ouvre l'appli après la date d'archivage (pas à la seconde près).
- **Les messages supprimés ne sont pas récupérables.**
