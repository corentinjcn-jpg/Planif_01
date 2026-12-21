# v3.4.0

## À faire après avoir récupéré cette version
1. **Republier `firestore.rules`** (nouvelle collection `users` pour les photos de profil).
2. Garde TON `lib/firebase_options.dart` (celui du zip est un fichier temporaire).
3. `flutter pub get` (nouveau paquet : `app_links`).
4. Pour les liens d'invitation : voir `GUIDE_LIENS.md`.

## Nouveau
- **9 thèmes graphiques** (les 5 anciens sont remplacés) : Rouge & or (par défaut), Sarcelle, Ardoise, Nuit dorée,
  Forêt, Bleu nuit, Rose, Violet, Soleil. Chacun = ton image en fond (assombrie, légèrement floutée, voile dégradé,
  cartes sombres) + une palette (boutons, onglets, bulles du chat…) choisie pour que tout reste lisible.
  Visible sur la carte de la soirée (accueil) et sur toute la page de la soirée.
- **Photo de profil** : Profil › touche ton portrait (appareil photo). Visible des autres (liste des participants,
  amis, notifications). Petite miniature de ≈ 8 Ko dans Firestore (`users/<uid>`).
- **Amis** : touche un ami dans Profil › Ami(e)s pour le **renommer** (le surnom s'affiche dans les discussions)
  ou le **retirer**.
- **Liens d'invitation** `https://<projet>.web.app/join/CODE`, cliquables ; l'appli les ouvre et rejoint la soirée.
- **Album de l'accueil** : photos de tes soirées tirées au hasard à chaque lancement (dès qu'il y en a).
- Fondu entre la liste des soirées et l'album.

## Corrections
- Recherche de musique : avec le clavier, la feuille ne monte plus jusqu'en haut de l'écran.
- Export Deezer sur téléphone : le lien Soundiiz s'ouvre dans une fenêtre de navigateur intégrée (l'appli Deezer
  ne le capte plus) ; bouton « Copier le lien Soundiiz » en secours.
