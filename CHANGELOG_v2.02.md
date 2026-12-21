# v2.02
- Création de soirée refaite : une seule page guidée (quoi / quand / où / combien / qui ramène quoi / options),
  aperçu en direct de la carte, bouton « Créer » toujours visible.
  - Nom : autocomplétion (types de soirée, anciennes soirées « Refaire comme… »), l'emoji s'adapte au nom.
  - Date / heure : raccourcis (Ce soir, Demain, Samedi…, 18h→23h) + sélecteurs existants.
  - Lieu : autocomplétion d'adresses (API publique api-adresse.data.gouv.fr) + adresses déjà utilisées.
  - Nombre de personnes : puces + stepper.
  - Liste de courses dès la création, avec idées selon le type de soirée.
- Liste de courses : nouveau design en grille de cartes (modèle), compteur total/limite,
  « Moi : n » avec − / +, barre de progression, ajout avec autocomplétion et limite, menu « ⋯ » organisateur.
- Nouveau : dépendance `http` (faire `flutter pub get`), permission INTERNET Android.
