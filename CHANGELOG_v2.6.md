# v2.6
- Transitions : plus aucune superposition entre pages (changement d'onglet, ouverture d'une soirée, écran d'ouverture).
  Les pages sont pleines et glissent par-dessus l'ancienne ; les onglets font un fondu « sortie puis entrée ».
- Fluidité : flou d'arrière-plan des cartes retiré (très coûteux, quasi invisible), `RepaintBoundary` sur les pages et les listes.
- Marque : le texte « lanif » est supprimé ; le logo est dans un rond blanc avec un léger « pop » au toucher (décoratif).
- Cartes d'accueil de soirée : correction du texte géant rouge souligné de jaune et du débordement (pas de Material parent).
- Carte « Tes amis » : « C'est l'occasion de se faire des amis ! » quand on ne connaît personne.
- Chat : messages plus gros, prénom en couleur, heure discrète à droite ; « + » à côté du prénom si pas ami, petite flèche sinon.
- Participants : fiche cliquable (liste et chat), « Ajouter aux amis », renommer un ami (surnom visible partout), retirer des amis.
- Amis et surnoms gardés sur l'appareil (nouvelle dépendance : shared_preferences → lancer `flutter pub get`).
