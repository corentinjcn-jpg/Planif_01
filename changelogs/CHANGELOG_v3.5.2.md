# v3.5.2
- Windows : correctif du build (C2338 / STL1011 coroutine) dans windows/CMakeLists.txt. Il faut aussi installer « ATL » dans Visual Studio Installer (erreur atlbase.h).
- Export playlist : le lien s'ouvre toujours sur le site web (page intégrée sur téléphone, navigateur sur Windows), jamais dans l'appli Deezer. Nouvelle dépendance webview_flutter.
- Adresse : ne dépasse plus du cadre (carte de soirée et onglet Infos).
- Album de l'accueil 50 % plus petit.
- Soirées publiques : toucher la carte ouvre la soirée floutée avec « Rejoindre », puis l'animation d'accueil.
- Cartes d'accueil aux couleurs du thème de la soirée.
- Photos de profil : cartes d'accueil et bulles du chat.
- Notification de message : touche = ouvre le Chat de la soirée ; pas de notification quand la soirée est déjà ouverte.
