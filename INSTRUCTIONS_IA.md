# Règle obligatoire pour toute IA qui modifie cette application
À CHAQUE fois qu'une version de l'application est envoyée, sans exception :
1. Mettre à jour la fenêtre pop-up affichée à l'ouverture : `kWhatsNewId`, `kWhatsNewTitle` et `kWhatsNewBody` dans `lib/config.dart`.
2. Changer la version dans `pubspec.yaml`.
3. Créer un NOUVEAU fichier `changelogs/CHANGELOG_vX.Y.Z.md` (X.Y.Z = version). Ne pas réécrire les anciens : tous les journaux restent dans le dossier `changelogs/`.
